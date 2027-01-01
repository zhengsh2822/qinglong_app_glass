/// 「今日定时调度」来源标签统一出口（仪表盘分段标签与异常明细页共用，避免多处手写不一致）。
///
/// 注意拉丁词 `crond` 外必须用**半角括号**：全角右括号 `）` 自带约半个字宽的右侧空白，
/// 在 `GlassSegmentedTab` 的居中布局里会让段落排版盒居中、但可见墨迹左偏
/// （1080px 真机实测墨迹中心比滑块中心左偏约 15px，左侧仅余 2px、右侧空 32px）；
/// 半角括号两侧字间距小且对称，选中小胶囊与文字墨迹中心一致。
const String kScheduleLabelPanel = '内置调度';
const String kScheduleLabelSystem = '系统调度(crond)';
