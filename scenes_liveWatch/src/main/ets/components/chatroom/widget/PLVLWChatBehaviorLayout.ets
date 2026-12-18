import { PLVLWUserLevelSpans } from './PLVLWUserLevelLabels'
import { PLVChatBehaviorData, PLVLiveSceneSDK } from '@polyvharmony/live-scenes-sdk'
import { lateInit } from '@polyvharmony/media-player-sdk'

/** 仅展示 SDK 提供的聊天末尾行为提醒。 */
@Component
export struct PLVLWChatBehaviorLayout {
  @StorageLink('plvlwUserLevelLabelRevision') private userLevelLabelRevision: number = 0
  @LocalStorageLink('sdk') sdk: PLVLiveSceneSDK = lateInit()
  @Prop data: PLVChatBehaviorData = new PLVChatBehaviorData()

  private nickname(): string {
    const nick = this.data.nick
    if (this.sdk.channelData.liveDetail?.hideViewerNicknameEnabled === 'Y'
      && this.data.userId !== this.sdk.channelData.viewerId && nick.length > 0) {
      return nick.substring(0, 1) + '*'.repeat(nick.length - 1)
    }
    return nick
  }
  private action(): ResourceStr {
    switch (this.data.kind) {
      case 'visit': return $r('app.string.plvlw_chat_behavior_visit')
      case 'like': return $r('app.string.plvlw_chat_behavior_like')
      case 'follow': return $r('app.string.plvlw_chat_behavior_follow')
      default: return $r('app.string.plvlw_chat_behavior_reconnect')
    }
  }
  build() {
    Row() {
      Row({ space: 4 }) {
        if (this.data.userLevels.length > 0) {
          Text() { PLVLWUserLevelSpans(() => this.data.userLevels, true, () => this.userLevelLabelRevision) }
            .constraintSize({ maxWidth: '35%' })
            .flexShrink(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        if (this.data.nick.length > 0) {
          Text(this.nickname())
            .fontSize(12)
            .fontColor('#99FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: 82 })
        }
        Text(this.action())
          .fontSize(12)
          .fontColor(Color.White)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .flexShrink(1)
        if (this.data.kind === 'like' && this.data.count > 1) {
          Text(`×${this.data.count}`)
            .fontSize(12)
            .fontColor(Color.White)
        }
      }
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .backgroundColor('#33000000')
      .borderRadius(12)
      .constraintSize({ maxWidth: '100%' })
    }
    .width('100%')
    .padding({ bottom: 5 })
    .hitTestBehavior(HitTestMode.None)
  }
}
