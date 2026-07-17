// ========================================
// config.js — CPA备考 全局配置
// ========================================
// 修改 CLOUDBASE_ENV_ID 为你自己的 CloudBase 环境 ID
// 获取方式：微信开发者工具 → 云开发 → 设置 → 环境ID

const CPA_CONFIG = {
  // CloudBase 环境 ID（必填！去 CloudBase 控制台复制）
  CLOUDBASE_ENV_ID: 'your-env-id',  // ← 替换为你的环境ID，如 'cpa-study-6gxxx'

  // 应用版本
  APP_VERSION: '2.0.0',

	  // 默认设置
	  DEFAULTS: {
	    examDate: '2026-08-29',
	    workdayHours: 2,          // 工作日每日目标（周一~周五）
	    weekendHours: 4,          // 周末每日目标（周六~周日）
	    dailyHours: 2,            // [兼容] 旧版单一目标
	    dailyStudyHours: 3,       // v4.6: 每日学习时长（用于验证模块每日容量检查，自动由 workdayHours/weekendHours 加权计算）
	    validationMode: 'confirm', // v4.6: 验证模式 'confirm' | 'strict' | 'silent'
	    dailyKnowledge: 2,
	    dailyExercises: 3
	  }
};
