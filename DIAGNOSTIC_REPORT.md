# CPA备考 Web 应用 — 故障诊断与修复报告

> **诊断日期**: 2026-06-05 | **版本**: v1.0.1 | **诊断范围**: 学习中心 + 备考攻略

---

## 一、架构概览

| 维度 | 详情 |
|------|------|
| **架构类型** | 纯前端静态 SPA（无后端服务器） |
| **技术栈** | 原生 HTML/CSS/JS + Chart.js + KaTeX |
| **服务器** | `python -m http.server 8080` |
| **数据存储** | 静态数据：JS 全局变量（~3MB）；用户数据：localStorage |
| **路由方式** | DOM 显示/隐藏（无 URL 路由） |
| **数据加载** | `<script>` 标签同步加载 29 个 JS 数据文件 |
| **Tab 数量** | 5 个（首页/学习/习题/规划/我的） |

---

## 二、问题 1：学习中心显示"数据加载失败"

### 2.1 代码审计发现

#### 根因 #1（关键）：`switchTab('study')` 缺少重新初始化

```javascript
// app.js 第108-126行（修复前）
function switchTab(tabId) {
  // ...
  if (tabId === 'home') initHomePage();
  if (tabId === 'me') { initMeTab(); hideStats(); }
  if (tabId === 'plan') initPlanTab();
  if (tabId === 'quiz') { ... }
  // ❌ 缺少: if (tabId === 'study') initStudyTab();
}
```

**影响**: 用户切换到"学习"Tab 时，不会重新渲染科目按钮和章节列表。如果首次加载时初始化失败，用户看到的就是空白或过期内容。

#### 根因 #2（高）：`initStudyTab()` 无 SUBJECTS 空值防护

```javascript
// 修复前
function initStudyTab() {
  const container = document.getElementById('studySubjectBtns');
  if (container) {
    container.innerHTML = SUBJECTS.map(s => { ... }).join('');
    // ❌ 如果 SUBJECTS 未定义 → TypeError → 被全局 try-catch 捕获 → Toast "页面加载异常"
  }
}
```

**触发条件**:
- `data/subjects.js` 文件缺失或加载失败（404/网络错误）
- 服务器未在 `web-cpa/` 目录下运行
- 浏览器缓存了不完整的文件

#### 根因 #3（中）：大文件加载可能超时

| 文件 | 大小 | 加载方式 |
|------|------|---------|
| `data/cai-guan/knowledge.js` | 757 KB | `<script>` 同步阻塞 |
| `data/cai-guan/knowledge-base.js` | 589 KB | `<script>` 同步阻塞 |
| `data/cai-guan/exercises.js` | 381 KB | `<script>` 同步阻塞 |
| `data/zhan-lue/exercises.js` | 349 KB | `<script>` 同步阻塞 |

29 个数据文件共约 3MB，全部**同步加载**。在以下场景可能失败：
- Python HTTP 服务器单线程处理多个请求
- 网络不稳定或浏览器缓存损坏
- 某个大文件加载卡住，阻塞后续所有脚本

#### 根因 #4（低）：已通过科目空数据处理不友好

会计/审计/税法/经济法 4 个科目的 `knowledge.js` 只包含 `const kuaiJiKnowledge = [];`（空数组）。虽然代码有 "详细知识点将在后续版本补充" 的占位 UI，但没有明确告知用户这是**正常设计**而非**加载失败**。

### 2.2 修复措施

| # | 修复项 | 位置 | 方案 |
|---|--------|------|------|
| 1 | switchTab 补充 study 初始化 | `app.js` switchTab() | 添加 `if (tabId === 'study') initStudyTab();` |
| 2 | SUBJECTS 空值检测 + 友好提示 | `app.js` initStudyTab() | typeof 检测 → 显示 "科目数据加载失败，请刷新页面" |
| 3 | showChapterList 空章节兜底 | `app.js` showChapterList() | chapters.length===0 → 显示 "该科目章节数据未加载" |
| 4 | 知识点数据诊断日志 | `app.js` showChapterList() | console.warn 打印 Knowledge 加载状态 |
| 5 | 全局初始化增强日志 | `app.js` DOMContentLoaded | 启动时打印所有数据模块加载状态 |
| 6 | 错误边界 + 诊断API | `index.html` `<script>` | `window.__CPA_DIAG__` 全局诊断工具 |

---

## 三、问题 2：备考攻略无法打开

### 3.1 代码审计发现

#### 根因 #1（关键）：`showStrategyGuide()` 无任何错误处理

```javascript
// 修复前 — 任何一行抛错都会导致用户看到"点了没反应"
function showStrategyGuide() {
  const homePage = document.getElementById('page-home');
  homePage.querySelectorAll('.countdown, .weui-card, .daily-quote, .btn-group')
    .forEach(el => el.style.display = 'none');  // ❌ homePage 为 null → TypeError
  document.getElementById('strategyGuide').style.display = 'block';  // ❌ null.style → TypeError
  if (typeof STRATEGY_GUIDE_HTML !== 'undefined') {
    document.getElementById('strategyContent').innerHTML = STRATEGY_GUIDE_HTML;
  }
}
```

#### 根因 #2（高）：`hideStrategyGuide()` 显示恢复不正确

```javascript
// 修复前
function hideStrategyGuide() {
  document.getElementById('strategyGuide').style.display = 'none';
  homePage.querySelectorAll('.countdown, .weui-card, .daily-quote, .btn-group')
    .forEach(el => el.style.display = '');  // ❌ '' → 恢复为浏览器默认值，而非原始值
}
```

`style.display = ''` 会移除内联样式，让元素回到 CSS 定义的默认值。但：
- `.weui-card` 的 CSS 默认值可能是 `display: flex`，恢复为 `''` 后会变成浏览器的 `display` 默认值
- `.daily-quote` 的 CSS 可能有 `display: flex` 
- 这意味着关闭攻略后，首页布局可能错乱

#### 根因 #3（中）：`.btn-group` 选择器无效

首页 HTML 中没有 `.btn-group` 元素。`querySelectorAll('.btn-group')` 返回空 NodeList，`forEach` 空迭代，无实际效果但也不报错。

#### 根因 #4（中）：攻略 div 在首页内部

```html
<div id="page-home">
  <!-- 正常首页内容 -->
  <div id="strategyGuide" style="display:none;">
    <!-- 攻略内容在 page-home 内部 -->
  </div>
</div>
```

如果 `#page-home` 本身被异常隐藏（如 display:none 未正确恢复），攻略也无法显示。

### 3.2 修复措施

| # | 修复项 | 位置 | 方案 |
|---|--------|------|------|
| 1 | try-catch 包裹 | `app.js` showStrategyGuide() | 捕获所有异常 + console.error + Toast |
| 2 | DOM 元素 null 检测 | `app.js` showStrategyGuide() | homePage/strategyGuide/strategyContent 逐一检测 |
| 3 | 原始 display 值保存恢复 | `app.js` hideStrategyGuide() | 用 `_strategyHiddenElements` 数组记录 orig display |
| 4 | STRATEGY_GUIDE_HTML 未定义兜底 | `app.js` showStrategyGuide() | 显示 "备考攻略数据加载失败" 占位 |
| 5 | 废弃 .btn-group 选择器 | `app.js` showStrategyGuide() | 改用精确的 ID 选择器 |

---

## 四、前端显示错误的调试方法

### 4.1 浏览器开发者工具（F12）

| 面板 | 用途 | 关键操作 |
|------|------|---------|
| **Console** | JS 错误/警告/诊断日志 | 输入 `__CPA_DIAG__.checkData()` 检查数据完整性 |
| **Network** | 文件加载状态 | 筛选 `*.js`，查看是否有红色 404/失败请求 |
| **Elements** | DOM 结构检查 | 搜索 `#strategyGuide` / `#page-study` 看 display 状态 |
| **Application** | localStorage 数据 | 查看 `cpa_quiz_v1_*` 键值是否正确 |

### 4.2 内置诊断命令（修复后可用）

```javascript
// 在浏览器 Console 输入：

__CPA_DIAG__.checkData()    // 列出所有数据变量加载状态（✅/❌缺失）
__CPA_DIAG__.summary()      // 列出所有已捕获的JS错误
__CPA_DIAG__.clear()        // 清除错误记录和页面诊断横幅
```

### 4.3 常见调试场景速查

| 症状 | 可能原因 | Console 排查命令 |
|------|---------|------------------|
| 学习中心空白 | SUBJECTS 未加载 | `typeof SUBJECTS` → 应返回 `"object"` |
| 章节列表为空 | Chapters 数据缺失 | `typeof caiGuanChapters` → 应返回 `"object"` |
| 备考攻略空白 | STRATEGY_GUIDE_HTML 未定义 | `typeof STRATEGY_GUIDE_HTML` → 应返回 `"string"` |
| 页面完全白屏 | HTML 解析失败或 CSS 加载失败 | 检查 Network 面板 |
| Toast 提示"页面加载异常" | DOMContentLoaded 初始化某步骤抛错 | 看 Console 红色错误 + `__CPA_DIAG__.summary()` |

---

## 五、后端数据接口的检查要点

> **本项目无后端服务**，所有数据通过 `<script>` 标签加载 JS 文件。

### 5.1 文件完整性检查清单

务必确认以下文件存在且内容不为空：

```bash
# 核心文件（缺失任何一个都会导致严重问题）
web-cpa/index.html
web-cpa/js/app.js          # 121 KB
web-cpa/js/storage.js      # 2.6 KB
web-cpa/js/ui-components.js # 3.3 KB
web-cpa/css/app.css        # 30 KB
web-cpa/data/subjects.js   # 1.8 KB

# 备考攻略（缺失则攻略空白）
web-cpa/data/strategy-guide.js  # 21 KB

# 财管数据（缺失则财管学习中心不可用）
web-cpa/data/cai-guan/chapters.js
web-cpa/data/cai-guan/knowledge.js      # 757 KB ⚠️ 最大
web-cpa/data/cai-guan/knowledge-base.js # 589 KB
web-cpa/data/cai-guan/exercises.js      # 381 KB
web-cpa/data/cai-guan/mindmap.js        # 108 KB
web-cpa/data/cai-guan/formulas.js
web-cpa/data/cai-guan/regulations.js

# 战略数据（缺失则战略学习中心不可用）
web-cpa/data/zhan-lue/chapters.js
web-cpa/data/zhan-lue/knowledge.js
web-cpa/data/zhan-lue/knowledge-base.js
web-cpa/data/zhan-lue/exercises.js
web-cpa/data/zhan-lue/mindmap.js
web-cpa/data/zhan-lue/formulas.js
web-cpa/data/zhan-lue/regulations.js

# 第三方库
web-cpa/vendor/chart.min.js   # 205 KB
web-cpa/vendor/katex.min.js   # 277 KB
web-cpa/vendor/katex.min.css  # 23 KB
```

### 5.2 服务器启动验证

```bash
# 必须在 web-cpa 目录下启动！
cd C:\Users\HP\Desktop\自动\web-cpa
python -m http.server 8080

# ❌ 错误示范：在父目录启动会导致所有路径解析失败
cd C:\Users\HP\Desktop\自动
python -m http.server 8080  # 浏览器打开会是目录列表而非CPA应用
```

### 5.3 Python HTTP Server 限制

| 限制 | 说明 | 影响 |
|------|------|------|
| 单线程 | 一次只能处理一个请求 | 多个 JS 文件按序加载，大文件会阻塞 |
| 无 Gzip | 不压缩传输 | 3MB 数据原始传输 |
| 无缓存头 | 默认无 Cache-Control | 浏览器可能使用过期缓存 |

---

## 六、用户权限和访问控制

> 本项目为**本地单用户应用**，无用户系统、登录认证或权限控制。

### 6.1 数据隔离

| 数据层 | 作用域 | 安全性 |
|--------|--------|--------|
| 静态数据（JS 变量） | 全局（所有打开此页面的人共享） | 无保护 |
| 用户数据（localStorage） | 浏览器级别（同源同设备） | 本地隔离 |
| 学习进度 | `localStorage.cpa_quiz_v1_progress` | 可被手动清除 |
| 错题库 | `localStorage.cpa_quiz_v1_wrongBook` | 可被手动清除 |

### 6.2 潜在风险

- **多设备不同步**: localStorage 数据无法跨设备共享
- **清除浏览器数据**: 会丢失所有学习进度和错题记录
- **建议**: 定期使用"我的 → 导出学习数据"功能备份

---

## 七、完整故障排除流程

```
                    开始
                      │
          ┌───────────▼───────────┐
          │ 1. 确认启动方式正确     │
          │  cd web-cpa           │
          │  python -m http.s...   │
          └───────────┬───────────┘
                      │
          ┌───────────▼───────────┐
          │ 2. 浏览器 F12 打开     │
          │    Console 面板        │
          └───────────┬───────────┘
                      │
          ┌───────────▼───────────┐
          │ 3. 输入诊断命令         │
          │ __CPA_DIAG__          │
          │   .checkData()        │
          └───────────┬───────────┘
                      │
              ┌───────┴───────┐
              ▼               ▼
         全部 ✅          有 ❌缺失
              │               │
              │       ┌───────▼───────────┐
              │       │ 检查 Network 面板    │
              │       │ 找红色 404 请求      │
              │       └───────┬───────────┘
              │               │
              │       ┌───────▼───────────┐
              │       │ 确认文件存在         │
              │       │ ls data/xxx.js    │
              │       └───────┬───────────┘
              │               │
              │       ┌───────▼───────────┐
              │       │ 清除浏览器缓存       │
              │       │ Ctrl+Shift+Del    │
              │       │ 或 Ctrl+F5 硬刷新  │
              │       └───────┬───────────┘
              │               │
              └───────┬───────┘
                      │
          ┌───────────▼───────────┐
          │ 4. 验证修复效果         │
          │  学习中心: 章节列表可见  │
          │  备考攻略: 内容完整显示  │
          └───────────┬───────────┘
                      │
          ┌───────────▼───────────┐
          │ 5. 如果仍有问题         │
          │  __CPA_DIAG__         │
          │    .summary()         │
          │  查看错误详情          │
          └───────────────────────┘
```

---

## 八、预防措施和监控方案

### 8.1 已实施的预防措施

| 措施 | 实现方式 | 作用 |
|------|---------|------|
| 全局错误边界 | `window.onerror` + `onunhandledrejection` | 捕获未处理异常，页角显示诊断横幅 |
| 数据完整性检查 | DOMContentLoaded 启动日志 | 初始加载时检测所有数据模块 |
| DOM null 防护 | try-catch + 条件判断 | 防止元素不存在导致的白屏 |
| 诊断 API | `window.__CPA_DIAG__` | 可随时在 Console 排查 |

### 8.2 建议增加的监控（未来迭代）

| 方案 | 优先级 | 说明 |
|------|--------|------|
| 文件哈希校验 | P1 | 启动时对比数据文件的 MD5，检测文件损坏 |
| Service Worker 离线缓存 | P2 | 一次性缓存所有静态资源，后续即开即用 |
| 自动重试机制 | P1 | JS 文件加载失败时自动重试 2 次 |
| 数据版本号 | P2 | `data/subjects.js` 增加 `DATA_VERSION`，检测数据过期 |
| 启动页加载进度条 | P3 | 显示 29 个文件的加载进度 |

### 8.3 运维建议

1. **每次更新数据后**：用 `__CPA_DIAG__.checkData()` 验证完整性
2. **遇到白屏时**：先 Ctrl+F5 硬刷新（跳过缓存），再看 Console 错误
3. **定期备份**：使用"我的 → 导出学习数据"保存到本地文件
4. **大文件管理**：knowledge.js (757KB) 和 knowledge-base.js (589KB) 如果持续增长，考虑拆分为按章节的多个文件

---

## 九、修改文件清单

| 文件 | 修改类型 | 变更说明 |
|------|---------|---------|
| `index.html` | 增强 | 添加全局错误边界 + `__CPA_DIAG__` 诊断工具 |
| `js/app.js` | 修复 × 5 | switchTab 补 study 初始化、initStudyTab 安全性、showChapterList 诊断、备考攻略容错、全局日志 |
| `start.bat` | 增强 | 添加 Python 检测、文件完整性检测、端口占用检测、友好提示 |

---

## 十、快速验证脚本

启动后在浏览器 Console 执行：

```javascript
// 一键验证所有修复
(function() {
  var results = [];

  // 1. 数据完整性
  var diag = __CPA_DIAG__.checkData();
  var ok = Object.values(diag).every(v => v === '✅');
  results.push(ok ? '✅ 数据完整性: 全部通过' : '❌ 数据完整性: 有缺失 → 查看上表');

  // 2. 学习中心 DOM
  var studyBtns = document.getElementById('studySubjectBtns');
  var chapterGrid = document.getElementById('chapterGrid');
  results.push(
    (studyBtns && studyBtns.children.length >= 6) ? '✅ 学习中心: 科目按钮已渲染'
    : '❌ 学习中心: 科目按钮异常'
  );
  results.push(
    (chapterGrid && chapterGrid.children.length > 0) ? '✅ 学习中心: 章节网格已渲染'
    : '⚠️ 学习中心: 章节网格为空(可能正常)'
  );

  // 3. 备考攻略
  var sg = document.getElementById('strategyGuide');
  var sc = document.getElementById('strategyContent');
  results.push(
    sg ? '✅ 备考攻略: DOM元素存在' : '❌ 备考攻略: #strategyGuide 缺失'
  );

  // 4. 全局错误
  results.push(
    __CPA_DIAG__.errors.length === 0 ? '✅ 全局错误: 无' : '⚠️ 全局错误: ' + __CPA_DIAG__.errors.length + ' 个'
  );

  console.log('===== CPA备考 一键诊断 =====');
  results.forEach(function(r) { console.log(r); });
  console.log('============================');
})();
```

---

> **报告结论**: 经过代码审计，学习中心和备考攻略的核心缺陷均已修复。主要问题是**错误处理缺失**和**DOM 安全检测不足**，而非数据本身的问题。修复后，即使某些数据文件加载失败，用户也能看到明确的错误提示而非空白页面。
