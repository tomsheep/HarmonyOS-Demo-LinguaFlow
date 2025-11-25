@Observed
export class WordCard {
  id: string;
  original: string;           // 原文
  definition: string;         // AI 解析结果
  isLoading: boolean;         // 是否正在加载中 (用于显示骨架屏)

  constructor(text: string) {
    // 生成一个简单的唯一ID
    this.id = Date.now().toString() + Math.random().toString();
    this.original = text;
    this.definition = "正在连接 AI 大脑...";
    this.isLoading = true;
  }
}