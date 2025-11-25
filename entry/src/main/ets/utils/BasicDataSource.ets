// 这是一个通用的 DataSource 实现，用于驱动 LazyForEach
export class BasicDataSource<T> implements IDataSource {
  private listeners: DataChangeListener[] = [];
  private originDataArray: T[] = [];

  constructor(data: T[]) {
    this.originDataArray = data;
  }

  public totalCount(): number {
    return this.originDataArray.length;
  }

  public getData(index: number): T {
    return this.originDataArray[index];
  }

  // 向列表头部添加数据 (Unshift)
  public addDataToHead(data: T): void {
    this.originDataArray.unshift(data);
    this.notifyDataAdd(0);
  }

  // 更新指定位置的数据
  public updateData(index: number, data: T): void {
    this.originDataArray[index] = data;
    this.notifyDataChange(index);
  }

  // 获取数据的索引
  public indexOf(data: T): number {
    return this.originDataArray.indexOf(data);
  }

  // --- 下面是必须实现的监听器管理代码 ---
  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const pos = this.listeners.indexOf(listener);
    if (pos >= 0) {
      this.listeners.splice(pos, 1);
    }
  }

  notifyDataAdd(index: number): void {
    this.listeners.forEach(listener => listener.onDataAdd(index));
  }

  notifyDataChange(index: number): void {
    this.listeners.forEach(listener => listener.onDataChange(index));
  }

  // 其他接口方法按需实现...
  notifyDataDelete(index: number): void {}
  notifyDataMove(from: number, to: number): void {}
  notifyDataReload(): void {}
}