#!/usr/bin/env Rscript
# ============================================================================
# dtbacktest 空白策略模板 —— 每写一个新策略，复制这个文件，改 4 处即可
# ----------------------------------------------------------------------------
# 使用步骤：
#   1. 另存为 02_我的策略.R；
#   2. 改“基础参数”和“策略参数”；
#   3. 在 prepare() 里用 data.table 向量化算指标/信号；
#   4. 在 sell_rule() / buy_rule() 里根据 ctx$bar 和 ctx$units 下单；
#   5. 去掉文件末尾注释，配置数据列映射、运行、画图。
#
# 记住三个原则：
#   A. prepare() 只使用“当前及过去”的数据，禁止 shift(type="lead")、中心化滚动、
#      全样本标准化或未来函数；
#   B. 规则函数里不要直接改 ctx$cash / ctx$units；只调用 ctx$buy_* / ctx$sell_*；
#   C. 先想清楚成交假设：默认 next_open（T 日收盘出信号，T+1 开盘成交）。
# ============================================================================

get_this_dir <- function() {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg) > 0L) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[[1L]]), winslash = "/")))
  }
  for (i in rev(seq_len(sys.nframe()))) {
    ofile <- sys.frame(i)$ofile
    if (!is.null(ofile)) return(dirname(normalizePath(ofile, winslash = "/")))
  }
  normalizePath(getwd(), winslash = "/")
}
this_dir <- get_this_dir()
project_dir <- dirname(this_dir)
if (!exists("dtbt_run", mode = "function")) {
  source(file.path(project_dir, "R", "dtbacktest.R"), encoding = "UTF-8")
}
library(data.table)

# ============================================================================
# 1. 基础参数：账户、区间、初始资金、成交制度与成本
# ============================================================================
cfg <- dtbt_config(
  initial_date    = "2015-01-05",   # 数据/指标预热起点
  start_date      = "2015-01-05",   # 从这一天开始允许交易
  end_date        = "2025-01-02",
  initial_capital = 1e6,
  portfolio       = "我的组合",
  account         = "我的账户",
  strategy        = "我的新策略",
  execution       = "next_open",    # 推荐；same_close 是更乐观的假设
  fee_bps         = 3,
  min_fee         = 5,
  slippage_bps    = 2,
  allow_leverage  = FALSE,
  max_leverage    = 1,
  annual_borrow_rate = 0,
  lot_size        = 100,
  annualization   = 252,
  risk_free_rate  = 0.02
)

# ============================================================================
# 2. 策略参数：所有可调数字集中在这里，规则函数里不要再写魔法数字
# ============================================================================
PARAMS <- list(
  # 示例：entry_n = 20, exit_n = 5
)

# ============================================================================
# 3. 策略主体（把 TODO 换成你的逻辑）
# ============================================================================
prepare_my_strategy <- function(dt, p) {
  # ---- 3.1 指标与信号：纯函数、向量化、不得修改行数/日期 ----
  # data.table 常用速度工具：
  #   dt[, ret := close / shift(close) - 1]
  #   dt[, ma20 := frollmean(close, 20, align = "right")]
  #   dt[, signal := fifelse(condition, 1L, 0L)]
  #   dt[, state := ... , by = run_id]
  # 千万不要用 future 数据：例如 shift(x, type = "lead") 是未来值；
  # 也不要写 frollmean(..., align = "center")。
  dt[]
}

sell_rule_my_strategy <- function(ctx, p) {
  # ---- 3.2 卖出规则：每天收盘后调用一次；只使用当前和过去信息 ----
  # 常用 ctx 字段：
  #   ctx$bar      当日行情+你在 prepare 里加的所有列（list）
  #   ctx$units    当前持仓份数；ctx$cash / ctx$equity / ctx$entry_equity
  #   ctx$state    本次回测专属的环境，可存自定义状态（每次 dtbt_run 重置）
  # 下单方法（不要直接改 ctx$units/ctx$cash）：
  #   ctx$sell_all(reason = "止损")
  #   ctx$sell_pct(0.5, reason = "减半")
  #   ctx$sell_units(100, reason = "卖 100 份")
  #
  # 示例：
  # if (ctx$units > 0 && isTRUE(ctx$bar$exit_signal)) {
  #   ctx$sell_all(reason = "exit signal")
  # }
  invisible(NULL)
}

buy_rule_my_strategy <- function(ctx, p) {
  # ---- 3.3 买入规则：每天收盘后调用一次（在 sell_rule 之后） ----
  # 下单方法：
  #   ctx$buy_value(金额, reason = "...")   固定金额
  #   ctx$buy_pct(0.5, reason = "...")       当前权益的比例
  #   ctx$buy_units(100, reason = "...")     固定份数（自动向下取整到 lot_size）
  # 仓位大小由下单金额决定；引擎自动检查现金/杠杆/整手/成本。
  #
  # 示例：
  # if (ctx$units == 0 && isTRUE(ctx$bar$entry_signal)) {
  #   ctx$buy_pct(1, reason = "entry signal")
  # }
  invisible(NULL)
}

strategy <- dtbt_strategy(
  name = "我的新策略",
  params = PARAMS,
  prepare = prepare_my_strategy,
  sell_rule = sell_rule_my_strategy,
  buy_rule = buy_rule_my_strategy
)

# ============================================================================
# 4. 数据适配：用 col_map 把任意 CSV 的列名改成标准名
# ============================================================================
# 标准列：symbol（可省略）、date、open、high、low、close
# 可选：amount、volume、prev_close 以及任意额外列（策略里可直接使用）。
#
# data_file <- file.path(project_dir, "data", "HS300.csv")
# col_map <- c(
#   symbol = "基金代码_FdCd", date = "交易日_TrdDt",
#   prev_close = "昨收盘(元)_PrevClPr", open = "开盘价(元)_OpPr",
#   high = "最高价(元)_HiPr", low = "最低价(元)_LoPr",
#   close = "收盘价(元)_ClPr", amount = "成交额(元)_TrdSum"
# )
# dt <- dtbt_load_csv(data_file, cfg, col_map = col_map, encoding = "GB18030")
# print(attr(dt, "dtbt_clean_report"))

# ============================================================================
# 5. 运行与输出
# ============================================================================
# result <- dtbt_run(dt, strategy, cfg)
# print(result)
# result$metrics                  # 所有指标，named numeric
# result$equity                   # 逐日权益/净值/回撤/仓位
# result$orders                   # 每笔订单（含未成交原因）
# result$trades                   # 已平仓回合
# result$prepared                 # 原始行情 + 你的信号列
#
# dtbt_plot(result, file = file.path(project_dir, "outputs", "my_strategy_nav.png"))
# fwrite(result$equity, file.path(project_dir, "outputs", "my_strategy_equity.csv"))
