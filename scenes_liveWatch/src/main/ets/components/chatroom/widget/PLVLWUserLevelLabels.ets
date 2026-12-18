import { LengthMetricsUnit } from '@kit.ArkUI'
import { image } from '@kit.ImageKit'
import { http } from '@kit.NetworkKit'
import { PLVSocketUserBean, PLVUserLevel } from '@polyvharmony/live-scenes-sdk'

class LevelLabel {
  key: string = ''
  pixels: image.PixelMap
  width: number
  height: number

  constructor(key: string, pixels: image.PixelMap, width: number, height: number) {
    this.key = key
    this.pixels = pixels
    this.width = width
    this.height = height
  }
}

class LevelIcon {
  pixels: image.PixelMap
  width: number
  height: number

  constructor(pixels: image.PixelMap, width: number, height: number) {
    this.pixels = pixels
    this.width = width
    this.height = height
  }
}

/** 将一个等级绘制为完整的行内元素，圆角和图文居中不依赖外层文字的基线。 */
class LevelLabelCache {
  private static readonly labels = new Map<string, LevelLabel>()
  private static readonly icons = new Map<string, Promise<LevelIcon | undefined>>()

  static get(level: PLVUserLevel, dark: boolean, foreground?: string): LevelLabel {
    const key = JSON.stringify(level) + ':' + dark + ':' + fp2px(9) + ':' + vp2px(1) + ':' + foreground
    const cached = LevelLabelCache.labels.get(key)
    if (cached) { return cached }
    const label = LevelLabelCache.draw(key, level, dark, undefined, foreground)
    LevelLabelCache.labels.set(key, label)
    const url = PLVUserLevel.icon(level.levelIcon)
    if (url) {
      let pending = LevelLabelCache.icons.get(url)
      if (!pending) {
        pending = LevelLabelCache.loadIcon(url)
        LevelLabelCache.icons.set(url, pending)
      }
      pending.then((icon: LevelIcon | undefined) => {
        if (!icon) { return }
        LevelLabelCache.labels.set(key, LevelLabelCache.draw(key, level, dark, icon, foreground))
        AppStorage.setOrCreate('plvlwUserLevelLabelRevision',
          (AppStorage.get<number>('plvlwUserLevelLabelRevision') ?? 0) + 1)
      })
    }
    return label
  }

  static actor(user?: PLVSocketUserBean): LevelLabel {
    const level = new PLVUserLevel()
    level.levelName = user?.getDisplayActor() ?? ''
    level.levelBgColor = user?.getDisplayActorBackground()
    return LevelLabelCache.get(level, true, user?.getDisplayActorForeground())
  }

  private static async loadIcon(url: string): Promise<LevelIcon | undefined> {
    const request = http.createHttp()
    try {
      const response = await request.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        connectTimeout: 5000,
        readTimeout: 5000
      })
      if (response.responseCode !== 200 || !(response.result instanceof ArrayBuffer)) { return undefined }
      const source = image.createImageSource(response.result)
      try {
        const pixels = await source.createPixelMap()
        const info = await pixels.getImageInfo()
        return new LevelIcon(pixels, info.size.width, info.size.height)
      } finally {
        source.release()
      }
    } catch (_) {
      return undefined
    } finally {
      request.destroy()
    }
  }

  private static draw(key: string, level: PLVUserLevel, dark: boolean, icon?: LevelIcon, foreground?: string): LevelLabel {
    const settings = new RenderingContextSettings(true)
    const measure = new OffscreenCanvasRenderingContext2D(1, 1, settings, LengthMetricsUnit.PX)
    measure.font = `${fp2px(9)}px sans-serif`
    let name = level.levelName ?? ''
    const iconHeight = icon ? vp2px(12) : 0
    const iconWidth = icon ? Math.min(vp2px(110), iconHeight * icon.width / Math.max(1, icon.height)) : 0
    const pad = vp2px(5)
    const gap = icon ? vp2px(2) : 0
    const maxTextWidth = Math.max(0, vp2px(220) - pad * 2 - iconWidth - gap)
    if (measure.measureText(name).width > maxTextWidth) {
      const characters = Array.from(name)
      while (characters.length > 0 && measure.measureText(characters.join('') + '…').width > maxTextWidth) {
        characters.pop()
      }
      name = characters.join('') + '…'
    }
    const metrics = measure.measureText(name)
    const height = Math.ceil(Math.max(vp2px(14), metrics.actualBoundingBoxAscent + metrics.actualBoundingBoxDescent + vp2px(2)))
    const width = Math.ceil(pad * 2 + iconWidth + gap + metrics.width)
    const canvas = new OffscreenCanvasRenderingContext2D(width, height, settings, LengthMetricsUnit.PX)
    const background = PLVUserLevel.color(level.levelBgColor)
    if (background) {
      canvas.fillStyle = LevelLabelCache.cssColor(background)
      const radius = height / 2
      canvas.beginPath()
      canvas.moveTo(radius, 0)
      canvas.arcTo(width, 0, width, height, radius)
      canvas.arcTo(width, height, 0, height, radius)
      canvas.arcTo(0, height, 0, 0, radius)
      canvas.arcTo(0, 0, width, 0, radius)
      canvas.closePath()
      canvas.fill()
    }
    if (icon) { canvas.drawImage(icon.pixels, pad, (height - iconHeight) / 2, iconWidth, iconHeight) }
    canvas.font = `${fp2px(9)}px sans-serif`
    canvas.fillStyle = foreground ? LevelLabelCache.cssColor(foreground)
      : background ? '#FFFFFF' : dark ? 'rgba(255,255,255,0.6)' : 'rgba(0,0,0,0.4)'
    canvas.textBaseline = 'alphabetic'
    canvas.fillText(name, pad + iconWidth + gap,
      (height + metrics.actualBoundingBoxAscent - metrics.actualBoundingBoxDescent) / 2)
    return new LevelLabel(key, canvas.getPixelMap(0, 0, width, height), px2vp(width), px2vp(height))
  }

  private static cssColor(color: string): string {
    const rgb = color.slice(-6)
    const alpha = color.length === 9 ? parseInt(color.substring(1, 3), 16) / 255 : 1
    return `rgba(${parseInt(rgb.substring(0, 2), 16)},${parseInt(rgb.substring(2, 4), 16)},${parseInt(rgb.substring(4, 6), 16)},${alpha})`
  }
}

/** 聊天、欢迎条和行为提醒共用的会员等级标签。 */
@Builder
export function PLVLWUserLevelSpans(levels: () => PLVUserLevel[] = () => [], dark: boolean = true, revision: () => number = () => 0) {
  ForEach(PLVUserLevel.display(levels()), (level: PLVUserLevel) => {
    ImageSpan(LevelLabelCache.get(level, dark).pixels)
      .width(LevelLabelCache.get(level, dark).width)
      .height(LevelLabelCache.get(level, dark).height)
      .verticalAlign(ImageSpanAlignment.CENTER)
      .accessibilityText(level.levelName)
    Span(' ').fontSize(9)
  }, (level: PLVUserLevel, index: number) => JSON.stringify(level) + ':' + index + ':' + revision())
}

/** 头衔与等级共用同一尺寸、字体和胶囊绘制。 */
@Builder
export function PLVLWUserActorSpan(user?: PLVSocketUserBean) {
  if (user?.getDisplayActor()) {
    ImageSpan(LevelLabelCache.actor(user).pixels)
      .width(LevelLabelCache.actor(user).width)
      .height(LevelLabelCache.actor(user).height)
      .verticalAlign(ImageSpanAlignment.CENTER)
      .accessibilityText(user?.getDisplayActor())
    Span(' ').fontSize(9)
  }
}
