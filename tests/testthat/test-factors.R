# crypto_factors() and crypto_test_portfolios(): offline against fake files,
# plus live checks of the published files.

fake_weekly_csv <- paste(
  "week_start,week_end,CMKT,CSIZE,CMOM,RF,n_coins",
  "2013-12-30,2014-01-05,0.2222703,,,1.34e-05,23",
  "2014-01-06,2014-01-12,-0.1145884,-0.01,0.02,9.6e-06,23",
  sep = "\n")
fake_daily_csv <- paste(
  "date,CMKT,CSIZE,CMOM,RF,n_coins",
  "2013-12-30,-0.007055,,,1.9e-06,23",
  sep = "\n")
fake_monthly_csv <- paste(
  "month,month_start,month_end,CMKT,CSIZE,CMOM,RF",
  "2014-01,2014-01-01,2014-01-31,0.0648796,,,4.11e-05",
  sep = "\n")
fake_coverage <- '{"n_weeks": 674, "published_at": "2026-12-01T16:05:19Z"}'

# Serves the fake files; `fail` is a regular expression of URLs that fail.
local_fake_ocp <- function(fail = "^$", env = parent.frame()) {
  calls <- new.env()
  calls$urls <- character()
  testthat::local_mocked_bindings(
    crosswalk_download = function(url, dest) {
      calls$urls <- c(calls$urls, url)
      if (grepl(fail, url)) return(FALSE)
      txt <- if (grepl("coverage\\.json$", url)) fake_coverage
             else if (grepl("_daily\\.csv$", url)) fake_daily_csv
             else if (grepl("_monthly\\.csv$", url)) fake_monthly_csv
             else fake_weekly_csv
      writeLines(txt, dest)
      TRUE
    }, .env = env)
  withr::defer(unlink(Sys.glob(file.path(tempdir(), "crypto2_ocp_*"))), envir = env)
  calls
}

test_that("crypto_factors() reads the right file for each combination", {
  calls <- local_fake_ocp()
  last <- function() utils::tail(calls$urls[!grepl("coverage\\.json$", calls$urls)], 1)
  crypto_factors(quiet = TRUE)
  expect_match(last(), "resolve/main/factors/factors_cg_investable\\.csv$")
  crypto_factors("cmc", lag = 1, quiet = TRUE)
  expect_match(last(), "factors/factors_cmc_investable_lag1\\.csv$")
  crypto_factors(calendar = "sharp", lag = 1, quiet = TRUE)
  expect_match(last(), "factors/calendars/factors_cg_sharp_lag1\\.csv$")
  crypto_factors(series = "all", quiet = TRUE)
  expect_match(last(), "factors/factors_cg_all\\.csv$")
  crypto_factors("cmc", series = "liu_investable", quiet = TRUE)
  expect_match(last(), "factors/liu/factors_cmc_liu_investable\\.csv$")
  crypto_factors(frequency = "daily", quiet = TRUE)
  expect_match(last(), "factors/daily/factors_cg_investable_daily\\.csv$")
})

test_that("crypto_factors() rejects combinations that are not published", {
  local_fake_ocp()
  expect_error(crypto_factors(frequency = "daily", calendar = "mon"), "calendar = \"sun\" and lag = 0 only")
  expect_error(crypto_factors(frequency = "monthly", lag = 1), "calendar = \"sun\" and lag = 0 only")
  expect_error(crypto_factors(series = "all", lag = 1), "weekly, for calendar = \"sun\"")
  expect_error(crypto_factors(series = "liu_all", frequency = "daily"), "weekly, for calendar = \"sun\"")
  expect_error(crypto_factors(lag = 2), "`lag` must be 0 or 1")
  expect_error(crypto_factors(version = "v1"), "no versioned release")
  expect_error(crypto_factors(calendar = "xyz"))
})

test_that("crypto_factors() returns clean types and attributes", {
  local_fake_ocp()
  expect_message(f <- crypto_factors(), "St\u00f6ckl & Pukrop \\(2026\\)")
  expect_named(f, c("week_start", "week_end", "CMKT", "CSIZE", "CMOM", "RF", "n_coins"))
  expect_s3_class(f$week_start, "Date")
  expect_type(f$n_coins, "integer")
  expect_true(is.na(f$CSIZE[1]) && is.na(f$CMOM[1]))
  expect_equal(f$CMKT, c(0.2222703, -0.1145884))
  expect_equal(attr(f, "published_at"), "2026-12-01T16:05:19Z")
  expect_equal(attr(f, "lag"), 0L)
  expect_equal(attr(f, "series"), "standard")
  # the citation message appears once per session
  expect_no_message(crypto_factors())

  d <- crypto_factors(frequency = "daily", quiet = TRUE)
  expect_named(d, c("date", "CMKT", "CSIZE", "CMOM", "RF", "n_coins"))
  m <- crypto_factors(frequency = "monthly", quiet = TRUE)
  expect_named(m, c("month", "month_start", "month_end", "CMKT", "CSIZE", "CMOM", "RF"))
  expect_type(m$month, "character")
  expect_s3_class(m$month_end, "Date")
})

test_that("crypto_factors() caches per URL, falls back to the mirror, and fails loudly", {
  calls <- local_fake_ocp()
  crypto_factors(quiet = TRUE)
  n <- length(calls$urls)
  crypto_factors(quiet = TRUE)
  expect_equal(length(calls$urls), n)
  crypto_factors(quiet = TRUE, refresh = TRUE)
  expect_gt(length(calls$urls), n)

  calls <- local_fake_ocp(fail = "huggingface")
  f <- crypto_factors("cmc", quiet = TRUE, refresh = TRUE)
  expect_equal(attr(f, "url"), "https://opencryptopricing.com/data/factors_cmc_investable.csv")
  expect_true(is.na(attr(f, "published_at")))

  local_fake_ocp(fail = ".")
  expect_error(crypto_factors(refresh = TRUE), "download of the factors failed")
})

test_that("crypto_test_portfolios() validates and reads the parquet file", {
  skip_if_not_installed("arrow")
  calls <- local_fake_ocp()
  passive <- data.frame(week_start = as.Date(c("2014-01-06", "2014-01-06")), ret = c(0.1, 0.2),
                        n = c(1L, 10L), index = c("btc", "top10_vw"), lag = 0L,
                        source = "cmc", calendar = "wed")
  local_mocked_bindings(crosswalk_download = function(url, dest) {
    calls$urls <- c(calls$urls, url)
    arrow::write_parquet(passive, dest)
    TRUE
  })
  expect_message(p <- crypto_test_portfolios("cmc", "passive", calendar = "wed"), "test portfolios")
  expect_match(calls$urls[length(calls$urls)], "test_assets/passive_cmc_wed\\.parquet$")
  expect_named(p, c("week_start", "index", "lag", "ret", "n", "source", "calendar"))
  expect_type(p$n, "integer")
  expect_equal(attr(p, "type"), "passive")
  expect_error(crypto_test_portfolios(calendar = "xyz"))
  expect_error(crypto_test_portfolios(version = "v2"), "no versioned release")
})

test_that("crypto_test_portfolios() fails loudly when the download fails", {
  skip_if_not_installed("arrow")
  local_fake_ocp(fail = ".")
  expect_error(crypto_test_portfolios(refresh = TRUE), "download of the test portfolios failed")
})

test_that("crypto_factors() reproduces the published CSV exactly (live)", {
  skip_on_cran()
  skip_if_offline()
  f <- crypto_factors("cg", quiet = TRUE, refresh = TRUE)
  web <- utils::read.csv("https://opencryptopricing.com/data/factors_cg_investable.csv",
                         na.strings = "")
  expect_equal(nrow(f), nrow(web))
  expect_identical(f$CMKT, web$CMKT)
  expect_identical(f$CSIZE, web$CSIZE)
  expect_identical(f$week_start, as.Date(web$week_start))
  expect_match(attr(f, "published_at"), "^\\d{4}-\\d{2}-\\d{2}T")
})

test_that("passive test portfolios hold 18 indices and both lags (live)", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not_installed("arrow")
  p <- crypto_test_portfolios("cmc", "passive", quiet = TRUE)
  expect_equal(length(unique(p$index)), 18L)
  expect_setequal(unique(p$lag), 0:1)
})
