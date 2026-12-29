import { http } from '@kit.NetworkKit';
import { ConfigManager } from '../utils/ConfigManager';

export class AiService {

  /**
   * 调用 AI 获取释义
   * @param text 输入的单词或句子
   * @returns 解析后的文本
   */
  static async resolveWord(text: string): Promise<string> {
    // --- 真实开发模式 (你需要填入 API Key) ---
    const apiKey = ConfigManager.getApiKey();
    const url = ConfigManager.getApiUrl();

    const req: http.HttpRequest = http.createHttp();
    try {
      let response = await req.request(url, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${apiKey}`
        },
        extraData: {
          model: "deepseek-chat",
          messages: [
            {role: "system", content: "你是一个语言私教。请用中文解释这个词，并给出一个例句。使用纯文本回答，不要 markdown， 不要超过 100个字"},
            {role: "user", content: text}
          ]
        }
      });
      // 解析 JSON response.result ...
      return JSON.parse(response.result as string).choices[0].message.content;
    } catch(e) {
      return "网络请求失败: " + JSON.stringify(e);
    } finally {
      req.destroy();
    }

    // --- 演示/Mock 模式 (无需 Key 即可运行) ---
    // 模拟网络延迟 1.5秒
    // await new Promise<void>((resolve) => {
    //   setTimeout(resolve, 1500);
    // });
    // return `【AI 智能解析】\n\n针对 "${text}" 的分析：\n1. 含义：这是一个非常棒的示例词汇。\n2. 词性：名词/动词\n3. 例句：HarmonyOS is amazing!\n\n(此为本地模拟数据，请在 AiService.ets 中配置真实 API Key)`;
  }
}