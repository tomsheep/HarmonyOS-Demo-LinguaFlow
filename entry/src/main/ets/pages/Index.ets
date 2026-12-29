import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit'; // 如果要处理文件URI，需要这个
import { WordCard } from '../model/WordCard';
import { BasicDataSource } from '../utils/BasicDataSource';
import { AiService } from '../services/AiService';

@Entry
@Component
struct Index {
  // 核心数据源，使用工具类包装
  private dataSource: BasicDataSource<WordCard> = new BasicDataSource([]);


  private async handleDrop(event: DragEvent) {
    let data = event.getData();
    if (!data) return;

    let records = data.getRecords();

    // 遍历所有拖进来的数据
    for (let record of records) {
      // 获取这条记录包含的所有数据类型
      let types = record.getTypes();

      // --- 情况 A: 纯文本 ---
      if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
        let textEntry = record.getEntry(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT) as uniformDataStruct.PlainText;
        let content = textEntry.textContent;

        let newCard = new WordCard(content, 'text');
        this.dataSource.addDataToHead(newCard);
        this.fetchAiResult(newCard);
      }

      // --- 情况 B: 内存位图 (OpenHarmonyPixelMap) ---
      // 这种通常是 App 内部拖拽，或者某些截图工具生成的
      else if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
        let pixelMapEntry = record.getEntry(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP) as uniformDataStruct.PixelMap;
        let pixelMap = pixelMapEntry.pixelMap;

        let newCard = new WordCard(pixelMap, 'image');
        this.dataSource.addDataToHead(newCard);
        this.fetchOcrAndAiResult(newCard);
      }

      // --- 情况 C: 文件路径 (FileUri) ---
      else if (types.includes(uniformTypeDescriptor.UniformDataType.FILE_URI)) {
        let fileUriEntry = record.getEntry(uniformTypeDescriptor.UniformDataType.FILE_URI) as uniformDataStruct.FileUri;
        let uri = fileUriEntry.oriUri; // 获取文件路径: file://...

        console.info("收到图片文件路径: " + uri);

        // 这里我们需要把 uri 转成 PixelMap 显示出来
        try {
          const file: fileIo.File = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
          try {
            const imageSource: image.ImageSource = image.createImageSource(file.fd);
            try {
              const pixelMap: image.PixelMap = await imageSource.createPixelMap();
              const newCard: WordCard = new WordCard(pixelMap, 'image');
              this.dataSource.addDataToHead(newCard);
              this.fetchOcrAndAiResult(newCard);
            } finally {
              await imageSource.release();
            }
          } finally {
            await fileIo.close(file);
          }
        } catch (e) {
          console.error("读取拖拽文件失败: " + JSON.stringify(e));
        }
      }
    }
  }

  // 模拟 OCR 服务
  private async fetchOcrAndAiResult(card: WordCard) {
    // 1. 模拟 OCR 识别耗时
    await new Promise<void>(r => setTimeout(r, 1000));
    // 假设识别出了图片里的字
    let ocrText = "HarmonyOS Architecture";

    // 2. 将识别结果更新到卡片 (此时用户看到图片下发显示了文字)
    card.original = ocrText;

    // 3. 继续调用 AI 解释这个词
    this.fetchAiResult(card);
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
          Text("将文字/图片拖拽到此处")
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
      // 注册拖拽接收
      .allowDrop([
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
        uniformTypeDescriptor.UniformDataType.IMAGE
      ])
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
      // 动态渲染：如果是图片，显示图片；如果是文字，显示文字
      if (this.card.type === 'image' && this.card.imagePixelMap) {
        Image(this.card.imagePixelMap)
          .width('100%')
          .height(150) // 固定高度或自适应
          .objectFit(ImageFit.Contain)
          .borderRadius(8)
          .margin({ bottom: 8 })

        // OCR 结果展示
        if (this.card.original !== "[图片内容]") {
          Text(`OCR识别: ${this.card.original}`)
            .fontSize(14)
            .fontColor(Color.Blue)
            .margin({ bottom: 8 })
        }
      } else {
        // 原文
        Text(this.card.original)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333')
          .margin({ bottom: 8 })
      }

      // 分割线
      Divider().color('#EEE').margin({ bottom: 8 })

      // 释义 (根据加载状态显示不同内容)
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