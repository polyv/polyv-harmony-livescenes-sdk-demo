/** 连麦平铺布局按实际容器尺寸计算，不依赖创建组件时的物理屏幕尺寸。 */
export class PLVSALinkMicGridGeometry {
  columnsTemplate: string = '1fr'
  gridWidth: number | string = '100%'
  gridHeight: number | string = '100%'
  itemWidth: number | string = '100%'
  itemHeight: number | string = '100%'

  constructor(viewerCount: number, containerWidth: number, containerHeight: number, isPortrait: boolean) {
    if (viewerCount <= 1 || containerWidth <= 0 || containerHeight <= 0) {
      return
    }
    const columns = viewerCount <= 4 ? 2 : (isPortrait ? 3 : 4)
    const rows = Math.ceil(viewerCount / columns)
    const aspectRatio = isPortrait ? 2 / 3 : 3 / 2
    // 同时限制宽高，避免宽屏、多行或分屏时格子超出容器。
    const itemWidth = Math.min(containerWidth / columns, containerHeight / rows * aspectRatio)
    const itemHeight = itemWidth / aspectRatio
    this.columnsTemplate = new Array<string>(columns).fill('1fr').join(' ')
    this.itemWidth = itemWidth
    this.itemHeight = itemHeight
    this.gridWidth = itemWidth * columns
    this.gridHeight = itemHeight * rows
  }
}
