#' Open Crypto Pricing factors
#'
#' Downloads the weekly, daily or monthly crypto factors of Open Crypto
#' Pricing: the market (`CMKT`), size (`CSIZE`) and momentum (`CMOM`)
#' factors and the risk-free rate (`RF`). The function only downloads and
#' tidies the published files; it computes nothing.
#'
#' The file is downloaded once per session and cached in `tempdir()`. It
#' comes from the Open Crypto Pricing dataset on Hugging Face; if that fails,
#' from its mirror on <https://opencryptopricing.com>. If both fail,
#' the function stops; it never returns partial data.
#'
#' @section Which series?:
#' * `series = "standard"` is the recommended benchmark: breakpoints within
#'   investable coins.
#' * `"all"` (all-coin breakpoints) and the Liu et al. (2022) series
#'   (`"liu_all"`, `"liu_investable"`) are for replication and comparison.
#' * Use the `calendar` that matches how you measure your returns:
#'   `"mon"` to `"sun"` are 7-day weeks closing on that weekday; `"sharp"`
#'   follows Liu et al. (January 1-7 is week 1).
#' * `lag = 1`: same weeks, returns measured one day later (close of
#'   `week_start` to close of `week_end`), for strategies that trade with a
#'   one-day delay.
#' * Daily and monthly series are the returns of exactly the standard weekly
#'   portfolios (buy-and-hold within the week; daily returns compound to the
#'   weekly series; months are complete calendar months).
#'
#' Valid combinations: the standard series is available weekly on all
#' calendars with lag 0 or 1, and daily and monthly on the `"sun"` calendar
#' with lag 0. All other series are weekly, `"sun"`, lag 0 only.
#'
#' The standard is frozen until a versioned re-derivation is released. Until
#' then only `version = "latest"` exists; record `attr(x, "published_at")`
#' when you cite the data.
#'
#' @param source `"cg"` (CoinGecko, default) or `"cmc"` (CoinMarketCap).
#' @param frequency `"weekly"` (default), `"daily"` or `"monthly"`.
#' @param series `"standard"` (default), `"all"`, `"liu_all"` or
#'   `"liu_investable"`; see "Which series?".
#' @param calendar Week calendar, one of `"sun"` (default), `"mon"`,
#'   `"tue"`, `"wed"`, `"thu"`, `"fri"`, `"sat"` or `"sharp"`.
#' @param lag Implementation lag in days, `0` (default) or `1`.
#' @param version Data version; only `"latest"` for now.
#' @param refresh Download again even if the file is cached this session.
#' @param quiet Suppress the one-time citation message.
#'
#' @return Tibble of decimal returns, `CMKT` in excess of `RF`:
#'   \item{week_start, week_end}{Weekly: first and last return date (Date).}
#'   \item{date}{Daily: return date (Date), instead of the week columns.}
#'   \item{month, month_start, month_end}{Monthly: `"YYYY-MM"` and the first
#'     and last day of the month (Date), instead of the week columns.}
#'   \item{CMKT, CSIZE, CMOM, RF}{Factor returns and risk-free rate. `CSIZE`
#'     and `CMOM` are `NA` in the early weeks.}
#'   \item{n_coins}{Number of coins in the market portfolio (not monthly).}
#'   Attributes `source`, `series`, `frequency`, `calendar`, `lag`,
#'   `version`, `url` (the file read) and `published_at` (release time, `NA`
#'   if unavailable).
#'
#' @source Stoeckl & Pukrop (2026), Open Crypto Pricing,
#'   <https://opencryptopricing.com>. Licensed under CC BY 4.0: cite the
#'   source when you use or redistribute the factors.
#'
#' @seealso [crypto_test_portfolios()] for test assets.
#'
#' @examples
#' \dontrun{
#' f <- crypto_factors()                       # weekly CoinGecko standard
#' attr(f, "published_at")                     # record for citation
#' crypto_factors("cmc", calendar = "wed", lag = 1)
#' crypto_factors(frequency = "monthly")
#' }
#'
#' @export
crypto_factors <- function(source = c("cg", "cmc"),
                           frequency = c("weekly", "daily", "monthly"),
                           series = c("standard", "all", "liu_all", "liu_investable"),
                           calendar = c("sun", "mon", "tue", "wed", "thu", "fri", "sat", "sharp"),
                           lag = 0, version = "latest", refresh = FALSE, quiet = FALSE) {
  source <- match.arg(source)
  frequency <- match.arg(frequency)
  series <- match.arg(series)
  calendar <- match.arg(calendar)
  if (length(lag) != 1 || !lag %in% c(0, 1)) {
    stop("crypto_factors(): `lag` must be 0 or 1.", call. = FALSE)
  }
  lag <- as.integer(lag)
  rev <- ocp_revision(version, "crypto_factors")
  if (series == "standard" && frequency != "weekly" && (calendar != "sun" || lag != 0L)) {
    stop("crypto_factors(): ", frequency, " factors exist for calendar = \"sun\" ",
         "and lag = 0 only.", call. = FALSE)
  }
  if (series != "standard" && (frequency != "weekly" || calendar != "sun" || lag != 0L)) {
    stop("crypto_factors(): series = \"", series, "\" exists weekly, for ",
         "calendar = \"sun\" and lag = 0 only.", call. = FALSE)
  }

  sfx <- if (lag == 1L) "_lag1" else ""
  path <- if (series == "standard" && frequency != "weekly") {
    sprintf("%s/factors_%s_investable_%s.csv", frequency, source, frequency)
  } else if (series == "standard" && calendar == "sun") {
    sprintf("factors_%s_investable%s.csv", source, sfx)
  } else if (series == "standard") {
    sprintf("calendars/factors_%s_%s%s.csv", source, calendar, sfx)
  } else if (series == "all") {
    sprintf("factors_%s_all.csv", source)
  } else {
    sprintf("liu/factors_%s_%s.csv", source, series)
  }
  # the mirror serves the latest files under the same paths, without factors/
  urls <- c(ocp_hf_url(paste0("factors/", path), rev),
            if (rev == "main") paste0(ocp_mirror, path))
  got <- ocp_fetch(urls, refresh, "crypto_factors", "the factors")

  raw <- utils::read.csv(got$file, stringsAsFactors = FALSE, na.strings = c("", "NA"))
  cols <- c(switch(frequency,
                   weekly = c("week_start", "week_end"),
                   daily = "date",
                   monthly = c("month", "month_start", "month_end")),
            "CMKT", "CSIZE", "CMOM", "RF",
            if (frequency != "monthly") "n_coins")
  f <- ocp_columns(raw, cols, "crypto_factors", "factor file")
  for (col in intersect(c("week_start", "week_end", "date", "month_start", "month_end"), cols)) {
    f[[col]] <- as.Date(f[[col]])
  }
  if (frequency == "monthly") f$month <- as.character(f$month)
  for (col in c("CMKT", "CSIZE", "CMOM", "RF")) f[[col]] <- as.numeric(f[[col]])
  if ("n_coins" %in% cols) f$n_coins <- as.integer(f$n_coins)

  ocp_cite("factors", quiet)
  attr(f, "source") <- source
  attr(f, "series") <- series
  attr(f, "frequency") <- frequency
  attr(f, "calendar") <- calendar
  attr(f, "lag") <- lag
  attr(f, "version") <- version
  attr(f, "url") <- got$url
  attr(f, "published_at") <- ocp_published_at(rev, refresh)
  f
}

#' Open Crypto Pricing test portfolios
#'
#' Downloads the weekly test assets of Open Crypto Pricing: quintile and
#' long-short portfolios sorted on coin characteristics, or passive
#' investable portfolios such as Bitcoin or the top-10 coins. Use them to
#' test asset-pricing models built on [crypto_factors()]. The function only
#' downloads and tidies the published files; it computes nothing.
#'
#' The files are parquet only, so the `arrow` package is required. A file is
#' downloaded once per session and cached in `tempdir()`; if the download
#' fails, the function stops.
#'
#' Characteristic portfolios cover 43 characteristics (41 for CoinMarketCap:
#' no OHLC-based `spread`, `yzvola`); the evaluation in Stoeckl & Pukrop
#' (2026) uses 37 of them. Both lags are included in the `lag` column; see
#' [crypto_factors()] for what `lag = 1` means.
#'
#' @inheritParams crypto_factors
#' @param type `"characteristics"` (default) or `"passive"`.
#' @param calendar Week calendar, one of `"sun"` (default), `"mon"`,
#'   `"tue"`, `"wed"`, `"thu"`, `"fri"`, `"sat"` or `"sharp"`.
#'
#' @return Long tibble of weekly decimal returns:
#'   \item{week_start}{First return date of the week (Date); the key to
#'     merge with [crypto_factors()].}
#'   \item{char}{Characteristics: the sorting characteristic.}
#'   \item{q}{Characteristics: `0` for the long-short portfolio, `1` to `5`
#'     for the quintiles.}
#'   \item{eval}{Characteristics: `"inv100m"` (sorted within coins of at
#'     least $100M) or `"cap1m"` (at least $1M).}
#'   \item{index}{Passive: the portfolio, e.g. `"btc"`, `"top10_vw"`,
#'     `"bitwise10_like"` (18 in total).}
#'   \item{lag}{Implementation lag, `0` or `1`.}
#'   \item{ret}{Return of the week.}
#'   \item{n}{Number of coins in the portfolio.}
#'   \item{source, calendar}{As requested.}
#'   Attributes `source`, `type`, `calendar`, `version` and `url`.
#'
#' @source Stoeckl & Pukrop (2026), Open Crypto Pricing,
#'   <https://opencryptopricing.com>. Licensed under CC BY 4.0.
#'
#' @examples
#' \dontrun{
#' # alpha of the equal-weighted top-10 portfolio
#' f <- crypto_factors("cg")
#' p <- crypto_test_portfolios("cg", "passive")
#' p <- p[p$index == "top10_ew" & p$lag == 0, ]
#' d <- merge(p, f, by = "week_start")
#' summary(lm(I(ret - RF) ~ CMKT + CSIZE + CMOM, data = d))
#' }
#'
#' @export
crypto_test_portfolios <- function(source = c("cg", "cmc"),
                                   type = c("characteristics", "passive"),
                                   calendar = "sun", version = "latest",
                                   refresh = FALSE, quiet = FALSE) {
  source <- match.arg(source)
  type <- match.arg(type)
  calendar <- match.arg(calendar, c("sun", "mon", "tue", "wed", "thu", "fri", "sat", "sharp"))
  rev <- ocp_revision(version, "crypto_test_portfolios")
  if (!requireNamespace("arrow", quietly = TRUE)) {
    stop("crypto_test_portfolios(): the test portfolios are published as parquet ",
         "files and need the 'arrow' package: install.packages(\"arrow\").",
         call. = FALSE)
  }
  path <- sprintf("test_assets/%s_%s_%s.parquet",
                  if (type == "characteristics") "charports" else "passive",
                  source, calendar)
  got <- ocp_fetch(ocp_hf_url(path, rev), refresh, "crypto_test_portfolios",
                   "the test portfolios")

  raw <- arrow::read_parquet(got$file)
  cols <- c("week_start",
            if (type == "characteristics") c("char", "q", "eval") else "index",
            "lag", "ret", "n", "source", "calendar")
  p <- ocp_columns(raw, cols, "crypto_test_portfolios", "test-portfolio file")
  p$week_start <- as.Date(p$week_start)
  for (col in intersect(c("q", "lag", "n"), cols)) p[[col]] <- as.integer(p[[col]])
  p$ret <- as.numeric(p$ret)

  ocp_cite("test portfolios", quiet)
  attr(p, "source") <- source
  attr(p, "type") <- type
  attr(p, "calendar") <- calendar
  attr(p, "version") <- version
  attr(p, "url") <- got$url
  p
}

# ---- shared helpers -----------------------------------------------------------

ocp_mirror <- "https://opencryptopricing.com/data/"
ocp_state <- new.env(parent = emptyenv())

# Hugging Face revision for a data version. Tagged versions ("v1", "v2", ...)
# will map to their tags once they exist.
ocp_revision <- function(version, fn) {
  versions <- c(latest = "main")
  if (length(version) != 1 || !version %in% names(versions)) {
    stop(fn, "(): version must be one of ", paste0("\"", names(versions), "\"", collapse = ", "),
         "; no versioned release has been tagged yet.", call. = FALSE)
  }
  versions[[version]]
}

ocp_hf_url <- function(path, rev = "main") {
  sub("resolve/main/", paste0("resolve/", rev, "/"), cg_url(path, host = "hf"), fixed = TRUE)
}

# Download the first of `urls` that works into a per-URL session cache.
ocp_fetch <- function(urls, refresh, fn, what) {
  for (url in urls) {
    cache <- file.path(tempdir(), paste0("crypto2_ocp_", gsub("[^A-Za-z0-9.]+", "_", sub("^https?://", "", url))))
    if (!refresh && file.exists(cache)) return(list(file = cache, url = url))
    if (crosswalk_download(url, cache)) return(list(file = cache, url = url))
    if (file.exists(cache)) unlink(cache)
  }
  stop(fn, "(): download of ", what, " failed. Check your connection and try again.",
       call. = FALSE)
}

ocp_columns <- function(raw, cols, fn, what) {
  missing <- setdiff(cols, names(raw))
  if (length(missing)) {
    stop(fn, "(): the ", what, " lacks column(s) ", paste(missing, collapse = ", "),
         "; its format may have changed.", call. = FALSE)
  }
  tibble::as_tibble(as.data.frame(raw)[, cols, drop = FALSE])
}

ocp_published_at <- function(rev, refresh) {
  got <- tryCatch(ocp_fetch(ocp_hf_url("factors/coverage.json", rev), refresh, "", ""),
                  error = function(e) NULL)
  if (is.null(got)) return(NA_character_)
  out <- tryCatch(jsonlite::fromJSON(got$file)$published_at, error = function(e) NULL)
  if (is.null(out)) NA_character_ else as.character(out)
}

ocp_cite <- function(what, quiet) {
  if (quiet || isTRUE(ocp_state[[what]])) return(invisible())
  ocp_state[[what]] <- TRUE
  message("Open Crypto Pricing ", what, " (CC BY 4.0). Please cite: St\u00f6ckl & Pukrop ",
          "(2026), opencryptopricing.com")
}
