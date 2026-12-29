import { Message, QueryChatResultParam } from '../model/dto/QueryChatParam';
import { IntelligentChatViewModel } from '../viewmodel/IntelligentChatViewModel';
import { PromptAction } from '@kit.ArkUI';
import { Choice } from '../model/ChatResponse';
import { ChatLineWidget } from '../view/ChatLineWidget';
import { MessageDataSource } from '../datasource/MessageDataSource';
import nativeModule from 'libentry.so';

@Entry
@Component
struct IntelligentChatPage {
  private uiContext: UIContext = this.getUIContext();
  private promptAction: PromptAction = this.uiContext.getPromptAction();
  private viewModel: IntelligentChatViewModel = new IntelligentChatViewModel();
  // 消息列表
  private msgList: MessageDataSource = new MessageDataSource();
  // 对话输入框的值
  @State chatInput: string = ''
  // 按钮的可见度
  @State sendButtonOpacity: number = 0.3;
  // 显示加载框
  @State isShowLoading: boolean = false;

  build() {
    Column() {
      this.TitleBar()
      this.ChatListView()
      this.ChatInputView()
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  private TitleBar() {
    Flex({ wrap: FlexWrap.NoWrap, alignItems: ItemAlign.Center }) {
      Image($r('app.media.ic_chevron_left'))
        .width(24)
        .height(24)
        .margin({ left: 15 })
        .onClick(() => {
          this.uiContext.getRouter().back();
        })
      Text($r('app.string.intelligent_chat'))
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .textAlign(TextAlign.Center)
        .align(Alignment.Center)
        .width('100%')
      Blank()
        .width(24)
        .height(24)
        .margin({ right: 15 })
    }
    .width('100%')
    .height(48)
    .shadow({
      radius: 4,
      color: 0x33000000,
      offsetX: 0,
      offsetY: 4
    })
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  private ChatListView() {
    List() {
      LazyForEach(this.msgList, (message: Message) => {
        ListItem() {
          ChatLineWidget({ msg: message })
        }
        .width('100%')
      }, (_message: Message, index: number) => `chat-list-key-${index}`)
    }
    .width('100%')
    .padding({ left: 10, right: 10 })
    .contentStartOffset(10)
    .contentEndOffset(10)
    .layoutWeight(1)
    .backgroundColor('#F8F7F8')
    .scrollBar(BarState.Off)
    .expandSafeArea([SafeAreaType.KEYBOARD], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
  }

  @Builder
  private ChatInputView() {
    Row() {
      TextInput({ text: this.chatInput })
        .height(40)
        .layoutWeight(1)
        .borderRadius(4)
        .margin({ right: 5 })
        .fontColor($r('sys.color.black'))
        .onChange((value: string) => {
          this.chatInput = value;
          if (this.chatInput === '') {
            this.sendButtonOpacity = 0.3;
          } else {
            this.sendButtonOpacity = 1.0;
          }
        })
      Button() {
        Text($r('app.string.send'))
          .fontColor(Color.White)
          .fontSize(16)
      }
      .type(ButtonType.Capsule)
      .width(70)
      .height(40)
      .backgroundColor('#4397F7')
      .margin({ right: 5 })
      .opacity(this.sendButtonOpacity)
      .onClick(async () => {
        try {
          if (this.chatInput === '') {
            return
          }
          // 显示加载框
          this.isShowLoading = true;
          // 写入到消息列表
          const message: Message = new Message('user', this.chatInput);
          this.msgList.pushData(message);

          // 构建请求体
          const requestMessageList = new Array<Message>();
          requestMessageList.push(new Message('user', this.chatInput));
          const param: QueryChatResultParam = new QueryChatResultParam("spark-x", "user_id", requestMessageList);
          const headers: Record<string, string> = {
            "Authorization": `Bearer ${nativeModule.getSparkAPIPassword()}`,
            "content-type": "application/json"
          }
          // 发起请求
          const chatResponse = await this.viewModel.queryData(param, headers)
          // 处理请求结果
          if (chatResponse.code === 0) {
            const choices: Choice[] = chatResponse.choices;
            for (const choicesElement of choices) {
              this.msgList.pushData(new Message(choicesElement.message.role, choicesElement.message.content));
            }

            // 清空对话框
            this.chatInput = '';
          } else {
            // 提示错误原因
            this.promptAction.openToast({
              message: chatResponse.message
            }).catch(() => {
            })
          }
        } catch (error) {
          console.log(JSON.stringify(error));
          const errorMsg: string = error?.message || String(error) || '未知错误';
          this.promptAction.openToast({
            message: errorMsg
          }).catch(() => {
          })
        } finally {
          this.isShowLoading = false;
        }
      })
      .visibility(this.isShowLoading ? Visibility.None : Visibility.Visible)

      // 加载框
      LoadingProgress()
        .width(48)
        .height(48)
        .color('#999999')
        .visibility(this.isShowLoading ? Visibility.Visible : Visibility.None)
    }
    .height(50)
    .backgroundColor(Color.White)
    .margin({
      left: 4,
      top: 4,
      right: 4,
      bottom: 4
    })
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
  }
}