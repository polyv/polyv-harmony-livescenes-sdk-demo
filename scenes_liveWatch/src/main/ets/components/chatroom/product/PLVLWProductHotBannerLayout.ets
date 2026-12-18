import {
  PLVLiveSceneSDK, PLVProductHotBannerData, PLVToastUtils, PLVShowJobDetailEvent, MenuType
} from '@polyvharmony/live-scenes-sdk'
import { lateInit, MutableObserver, watchStates } from '@polyvharmony/media-player-sdk'
import { PLVLWLayoutDataBus } from '../../../common/PLVLWLayoutDataBus'
import { pushToProductDetailPage } from '../../content/toolbar/product/PLVLWProductDetailPage'

/** 仅渲染 SDK 横幅数据，复用既有商品及职位详情入口。 */
@Component
export struct PLVLWProductHotBannerLayout {
  @Prop @Watch('updateVisibility') displayEnabled: boolean = true
  @LocalStorageLink('sdk') sdk: PLVLiveSceneSDK = lateInit()
  @Consume('layoutDataBus') layoutDataBus: PLVLWLayoutDataBus
  @State private data: PLVProductHotBannerData = new PLVProductHotBannerData()
  @State private flameScale: number = 1
  @State private countOpacity: number = 1
  private buying: boolean = false
  private observers: MutableObserver[] = []

  aboutToAppear(): void {
    this.sdk.productManager.hotBanner.data.observe(value => {
      this.data = value
      if (value.id > 0) {
        this.countOpacity = .4
        this.getUIContext().animateTo({ duration: 300, curve: Curve.EaseOut }, () => { this.countOpacity = 1 })
      }
    }).pushTo(this.observers)
    watchStates(() => this.updateVisibility()).pushTo(this.observers)
  }
  private updateVisibility(): void {
    // 先读取全部响应式输入，确保初始不可见时也订阅菜单、方向及聊天页的变化。
    const chat = this.layoutDataBus.chatTabStatus.value
    const portrait = this.layoutDataBus.isPortrait.value ?? true
    const menu = this.layoutDataBus.contentTabMenuStatus.value?.selectTabType
    const visible = portrait && this.displayEnabled
      && !!chat?.isEnableChatTab && !chat.isSelectQuizTab && menu === MenuType.CHAT
    this.sdk.productManager.hotBanner.setVisible(this, visible)
  }
  private tip(): ResourceStr {
    const tips = this.sdk.channelData.liveDetail?.productHotEffectTips
    const product = this.data.product
    const value = product?.isFinanceProduct() ? tips?.financeProductTips : product?.isPositionProduct() ? tips?.jobProductTips : tips?.normalProductTips
    return value || $r('app.string.plvlw_product_hot_banner_tip')
  }
  build() {
    Row() {
      if (this.data.id > 0 && this.displayEnabled) {
        Row({ space: 6 }) {
          if (this.data.product?.getCover()) {
            Image(this.data.product?.getCover())
              .width(48).height(48).borderRadius(4).objectFit(ImageFit.Cover)
          }
          Column({ space: 6 }) {
            Text(this.data.product?.name ?? '')
              .fontSize(14).fontColor('#FFFFFF').maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
            Row({ space: 4 }) {
              Image($r('app.media.plvlw_comment_atmosphere_flame'))
                .width(16).height(16).objectFit(ImageFit.Contain)
                .scale({ x: this.flameScale, y: this.flameScale })
                .animation({ duration: 600, iterations: -1, playMode: PlayMode.Alternate, curve: Curve.EaseInOut })
                .onAppear(() => { this.flameScale = 1.12 })
                .onDisAppear(() => { this.flameScale = 1 })
              Text(this.tip()).fontSize(12).fontColor('#FFFFFF').maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
                .translate({ y: 1 })
              Text(`×${this.data.value.toFixed(0)}`)
                .fontSize(18).fontStyle(FontStyle.Italic).fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF').maxLines(1).opacity(this.countOpacity)
            }.width('100%').alignItems(VerticalAlign.Center)
          }.alignItems(HorizontalAlign.Start).layoutWeight(1)
          Text('›').fontSize(22).fontColor('#FFFFFF').width(20).textAlign(TextAlign.Center)
        }
        .height(60).width('100%').constraintSize({ maxWidth: 300 })
        .padding({ left: 6, right: 8, top: 6, bottom: 6 }).borderRadius(8)
        .linearGradient({ angle: 90, colors: [['#80FF9310', 0], ['#80FF9310', .28], ['#4DFF9310', 1]] })
        .onClick(() => this.buy())
      }
    }
    .width('100%').height(this.data.id > 0 && this.displayEnabled ? 60 : 0)
    .hitTestBehavior(HitTestMode.Transparent)
  }
  private async buy(): Promise<void> {
    if (this.buying || !this.data.id) { return }
    const id = this.data.id; this.buying = true
    const product = await this.sdk.productManager.hotBanner.prepareToBuy()
    this.buying = false
    if (this.data.id !== id) { return }
    if (!product) { PLVToastUtils.shortShow($r('app.string.plvlw_product_hot_banner_unavailable')); return }
    if (product.isPositionProduct()) {
      const event = new PLVShowJobDetailEvent(); event.data = product
      this.sdk.interactManager.onShowJobDetail(event)
    } else if (product.buyType === 'inner') {
      PLVToastUtils.shortShow($r('app.string.plvlw_product_hot_banner_inner'))
    } else {
      pushToProductDetailPage(this.sdk.channelData.buildIFrameLinkParams(product.getLinkByType() ?? ''))
    }
  }
  aboutToDisappear(): void {
    this.sdk.productManager.hotBanner.setVisible(this, false)
    MutableObserver.disposeAll(this.observers)
  }
}
