import { image } from '@kit.ImageKit';

@Observed
export class WordCard {
  id: string;
  original: string;                // 原文
  definition: string;              // AI 解析结果
  isLoading: boolean;              // 是否正在加载中 (用于显示骨架屏)
  imagePixelMap?: image.PixelMap;  // 存储图片对象
  type: 'text' | 'image' = 'text'; // 类型标记

  constructor(content: string | image.PixelMap, type: 'text' | 'image') {
    this.id = Date.now().toString() + Math.random().toString();
    this.isLoading = true;
    this.definition = "正在连接 AI 大脑...";
    this.type = type;

    if (type === 'text') {
      this.original = content as string;
    } else {
      this.imagePixelMap = content as image.PixelMap;
      this.original = "[图片内容]"; // 占位符
    }
  }
}