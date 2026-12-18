import {
  PLVCommonConstants,
  PLVLiveSceneSDK,
  PLVCommentAtmosphereData,
  PLVLocalSpeakEvent,
  PLVChatroomError,
  PLVToastUtils
} from '@polyvharmony/live-scenes-sdk'
import { lateInit, MutableObserver } from '@polyvharmony/media-player-sdk'
import { PLVLWLayoutDataBus } from '../../../common/PLVLWLayoutDataBus'
import { PLVLWFaceManager } from '../../../common/PLVLWFaceManager'
import { PLVLWCommentAtmosphereText } from './PLVLWCommentAtmosphereText'

/** 只负责展示；聚合及 +1 发送状态由聊天 SDK 持有。 */
@Component
export struct PLVLWCommentAtmosphereLayout {
  @Prop displayEnabled: boolean = true
  @LocalStorageLink('sdk') sdk: PLVLiveSceneSDK = lateInit()
  @Consume('layoutDataBus') layoutDataBus: PLVLWLayoutDataBus
  @State private data: PLVCommentAtmosphereData = new PLVCommentAtmosphereData()
  @State private availableWidth: number = 280
  @State private flameScale: number = 1
  @State private countScale: number = 1
  private bounceTimer?: number
  private observers: MutableObserver[] = []

  aboutToAppear(): void {
    this.sdk.chatroomManager.commentAtmosphere.data.observe(value => {
      const bounce = value.visible && !value.leaving && value.id === this.data.id && value.count !== this.data.count
      this.getUIContext().animateTo({ duration: 300, curve: Curve.EaseOut }, () => {
        this.data = value
      })
      if (bounce) {
        this.countScale = 1.2
        clearTimeout(this.bounceTimer)
        this.bounceTimer = setTimeout(() => {
          this.getUIContext().animateTo({ duration: 150 }, () => { this.countScale = 1 })
        }, 0)
      }
    }).pushTo(this.observers)
  }

  build() {
    Row() {
      if (this.data.visible && this.displayEnabled) {
        Row({ space: 4 }) {
          Image($r('app.media.plvlw_comment_atmosphere_flame'))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
            .scale({ x: this.flameScale, y: this.flameScale })
            .animation({ duration: 600, iterations: -1, playMode: PlayMode.Alternate, curve: Curve.EaseInOut })
            .onAppear(() => { this.flameScale = 1.12 })
            .onDisAppear(() => { this.flameScale = 1 })

          Text() {
            ForEach(PLVLWCommentAtmosphereText.splitFaces(PLVLWCommentAtmosphereText.shorten(this.data.content)), (part: string) => {
              if (PLVLWFaceManager.hasFace(part)) {
                ImageSpan(PLVLWFaceManager.getFace(part))
                  .width(16)
                  .height(16)
                  .verticalAlign(ImageSpanAlignment.CENTER)
              } else {
                Span(part)
              }
            })
          }
          .fontSize(14)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: Math.max(0, this.availableWidth - 128) })

          Text('+1')
            .width(32)
            .height(20)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF9634')
            .textAlign(TextAlign.Center)
            .backgroundColor('#FFF5F7')
            .borderRadius(10)
            .onClick(() => this.sendPlusOne())

          Text(this.data.count > 999 ? '×999+' : `×${this.data.count}`)
            .fontSize(18)
            .fontStyle(FontStyle.Italic)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .maxLines(1)
            .scale({ x: this.countScale, y: this.countScale })
        }
        .height(26)
        .padding({ left: 8, right: 6 })
        .borderRadius(13)
        .linearGradient({ angle: 90, colors: [['#99FF8934', 0], ['#66FF9634', 1]] })
        .opacity(this.data.leaving ? 0 : 1)
        .translate({ x: this.data.leaving ? 24 : 0 })
        .transition(TransitionEffect.OPACITY.combine(TransitionEffect.translate({ x: -28 })))
        .hitTestBehavior(HitTestMode.Transparent)
      }
    }
    .width(PLVCommonConstants.FULL_PERCENT)
    .height(this.data.visible && this.displayEnabled ? 26 : 0)
    .onAreaChange((oldArea: Area, area: Area) => {
      this.availableWidth = Math.min(280, area.width as number)
    })
    .hitTestBehavior(HitTestMode.Transparent)
  }

  private sendPlusOne(): void {
    this.sdk.chatroomManager.commentAtmosphere.sendPlusOne().then((event: PLVLocalSpeakEvent | undefined) => {
      if (event) { this.layoutDataBus.onLocalChatEvent.setValue(event) }
    }).catch((error: PLVChatroomError) => {
      PLVToastUtils.shortShow(`speak fail: ${error.message}`)
    })
  }

  aboutToDisappear(): void {
    clearTimeout(this.bounceTimer)
    MutableObserver.disposeAll(this.observers)
  }
}
