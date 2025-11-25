import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

export class ConfigModel {
  apiKey: string = "";
  apiUrl: string = "";
}

export class ConfigManager {
  private static config: ConfigModel = new ConfigModel();

  static initSync(context: common.UIAbilityContext): void {
    try {
      const resourceManager = context.resourceManager;

      // 这会阻塞主线程一瞬间，读取小文件(config.json)完全没问题
      const fileData = resourceManager.getRawFileContentSync("config.json");

      // 解码
      const textDecoder = util.TextDecoder.create("utf-8");
      const jsonStr = textDecoder.decodeToString(fileData);

      ConfigManager.config = JSON.parse(jsonStr) as ConfigModel;
      console.info("配置同步加载成功");
    } catch (error) {
      console.error("配置加载失败: " + JSON.stringify(error));
    }
  }

  static getApiKey(): string {
    return ConfigManager.config.apiKey;
  }

  static getApiUrl(): string {
    return ConfigManager.config.apiUrl;
  }
}