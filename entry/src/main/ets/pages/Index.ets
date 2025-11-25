import { unifiedDataChannel, uniformTypeDescriptor } from '@kit.ArkData';
import { WordCard } from '../model/WordCard';
import { BasicDataSource } from '../utils/BasicDataSource';
import { AiService } from '../services/AiService';

@Entry
@Component
struct Index {
  // 核心数据源，使用工具类包装
  private dataSource: BasicDataSource<WordCard> = new BasicDataSource([]);

  // 1. 处理拖拽丢入事件 (Controller Logic)
  private handleDrop(event: DragEvent) {
    // 获取 UDMF 数据对象
    let data: unifiedDataChannel.UnifiedData = event.getData();
    if (!data) return;

    // 获取记录
    let records = data.getRecords();
    if (records.length > 0) {
      // 提取纯文本
      let textRecord = records[0] as unifiedDataChannel.PlainText;
      let content = textRecord.textContent;

      console.info(`LinguaFlow: 收到拖拽数据 -> ${content}`);

      // A. 立即在 UI 上创建一个“加载中”的卡片 (优化体验，减少等待感)
      let newCard = new WordCard(content);
      this.dataSource.addDataToHead(newCard);

      // B. 异步调用 AI 服务 (Service Logic)
      this.fetchAiResult(newCard);
    }
  }

  // 2. 调用 AI 并更新数据
  private async fetchAiResult(card: WordCard) {
    try {
      // 发起请求
      let result = await AiService.resolveWord(card.original);

      // 更新数据模型
      card.definition = result;
      card.isLoading = false;

      // 通知 UI 刷新指定位置
      // (在真实项目中，这里需要找到 card 在 dataSource 中的最新 index)
      let index = this.dataSource.indexOf(card);
      if (index !== -1) {
        this.dataSource.updateData(index, card);
      }
    } catch (err) {
      card.definition = "AI 罢工了，请检查网络。";
      card.isLoading = false;
      let index = this.dataSource.indexOf(card);
      if (index !== -1) this.dataSource.updateData(index, card);
    }
  }

  // 3. 构建 UI
  build() {
    Column() {
      // --- 标题栏 ---
      Text("LinguaFlow 流光单词")
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .width('100%')
        .padding({ left: 20, top: 40, bottom: 10 })
        .backgroundColor('#F1F3F5')

      // --- 区域 A: 开发者调试用 (内部拖拽源) ---
      // 方便在模拟器测试，长按这个黄色块拖到底下灰色块
      Text("💡 模拟器测试：长按拖拽我！")
        .fontSize(16)
        .fontColor('#856404')
        .backgroundColor('#FFF3CD')
        .padding(12)
        .borderRadius(8)
        .margin(15)
        .draggable(true) // 开启拖拽
        .onDragStart((event) => {
          let data = new unifiedDataChannel.UnifiedData();
          let record = new unifiedDataChannel.UnifiedRecord(
            uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
            { textContent: "HarmonyOS Next" }
          );
          data.addRecord(record);
          event.setData(data);
        })

      // --- 区域 B: 拖拽接收区 (Drop Zone) ---
      Row() {
        Column() {
          Image($r('app.media.startIcon')) // 默认图标，也可以换成系统图标
            .width(40)
            .height(40)
            .margin({ bottom: 10 })
          Text("将文字/单词拖拽到此处")
            .fontSize(16)
            .fontColor('#999')
        }
      }
      .width('90%')
      .height(120)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .borderStyle(BorderStyle.Dashed)
      .borderWidth(2)
      .borderColor('#DDE2E5')
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 20 })
      // !!! 核心：注册拖拽接收 !!!
      .allowDrop([uniformTypeDescriptor.UniformDataType.PLAIN_TEXT])
      .onDrop((event: DragEvent) => this.handleDrop(event))

      // --- 区域 C: 单词卡片列表 (高性能列表) ---
      List({ space: 15 }) {
        // 使用 LazyForEach 渲染海量数据
        LazyForEach(this.dataSource, (item: WordCard) => {
          ListItem() {
            // 引用下方的自定义组件
            WordCardItem({ card: item })
          }
        }, (item: WordCard) => item.id) // 键值生成器
      }
      .width('100%')
      .layoutWeight(1) // 占满剩余空间
      .padding({ left: 15, right: 15 })
    }
    .height('100%')
    .backgroundColor('#F1F3F5')
  }
}

// --- 自定义组件: 单个卡片 ---
// @Reusable 标记该组件可复用，滑动时性能极佳
@Reusable
@Component
struct WordCardItem {
  @ObjectLink card: WordCard;

  // 当组件被复用时调用，类似 Reset 数据
  aboutToReuse(params: Record<string, Object>) {
    this.card = params.card as WordCard;
  }

  build() {
    Column() {
      // 1. 原文
      Text(this.card.original)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333')
        .margin({ bottom: 8 })

      // 2. 分割线
      Divider().color('#EEE').margin({ bottom: 8 })

      // 3. 释义 (根据加载状态显示不同内容)
      if (this.card.isLoading) {
        // 简单的骨架屏效果
        Text("AI 正在思考中...")
          .fontSize(14)
          .fontColor('#999')
          .fontStyle(FontStyle.Italic)
      } else {
        Text(this.card.definition)
          .fontSize(16)
          .fontColor('#555')
          .lineHeight(24)
      }
    }
    .width('100%')
    .backgroundColor(Color.White)
    .borderRadius(12)
    .padding(20)
    .shadow({ radius: 8, color: '#0F000000', offsetY: 4 })
  }
}