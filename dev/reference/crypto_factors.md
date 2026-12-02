# Open Crypto Pricing factors

Downloads the weekly, daily or monthly crypto factors of Open Crypto
Pricing: the market (`CMKT`), size (`CSIZE`) and momentum (`CMOM`)
factors and the risk-free rate (`RF`). The function only downloads and
tidies the published files; it computes nothing.

## Usage

``` r
crypto_factors(
  source = c("cg", "cmc"),
  frequency = c("weekly", "daily", "monthly"),
  series = c("standard", "all", "liu_all", "liu_investable"),
  calendar = c("sun", "mon", "tue", "wed", "thu", "fri", "sat", "sharp"),
  lag = 0,
  version = "latest",
  refresh = FALSE,
  quiet = FALSE
)
```

## Source

Stoeckl & Pukrop (2026), Open Crypto Pricing,
<https://opencryptopricing.com>. Licensed under CC BY 4.0: cite the
source when you use or redistribute the factors.

## Arguments

- source:

  `"cg"` (CoinGecko, default) or `"cmc"` (CoinMarketCap).

- frequency:

  `"weekly"` (default), `"daily"` or `"monthly"`.

- series:

  `"standard"` (default), `"all"`, `"liu_all"` or `"liu_investable"`;
  see "Which series?".

- calendar:

  Week calendar, one of `"sun"` (default), `"mon"`, `"tue"`, `"wed"`,
  `"thu"`, `"fri"`, `"sat"` or `"sharp"`.

- lag:

  Implementation lag in days, `0` (default) or `1`.

- version:

  Data version; only `"latest"` for now.

- refresh:

  Download again even if the file is cached this session.

- quiet:

  Suppress the one-time citation message.

## Value

Tibble of decimal returns, `CMKT` in excess of `RF`:

- week_start, week_end:

  Weekly: first and last return date (Date).

- date:

  Daily: return date (Date), instead of the week columns.

- month, month_start, month_end:

  Monthly: `"YYYY-MM"` and the first and last day of the month (Date),
  instead of the week columns.

- CMKT, CSIZE, CMOM, RF:

  Factor returns and risk-free rate. `CSIZE` and `CMOM` are `NA` in the
  early weeks.

- n_coins:

  Number of coins in the market portfolio (not monthly).

Attributes `source`, `series`, `frequency`, `calendar`, `lag`,
`version`, `url` (the file read) and `published_at` (release time, `NA`
if unavailable).

## Details

The file is downloaded once per session and cached in
[`tempdir()`](https://rdrr.io/r/base/tempfile.html). It comes from the
Open Crypto Pricing dataset on Hugging Face; if that fails, from its
mirror on <https://opencryptopricing.com>. If both fail, the function
stops; it never returns partial data.

## Which series?

- `series = "standard"` is the recommended benchmark: breakpoints within
  investable coins.

- `"all"` (all-coin breakpoints) and the Liu et al. (2022) series
  (`"liu_all"`, `"liu_investable"`) are for replication and comparison.

- Use the `calendar` that matches how you measure your returns: `"mon"`
  to `"sun"` are 7-day weeks closing on that weekday; `"sharp"` follows
  Liu et al. (January 1-7 is week 1).

- `lag = 1`: same weeks, returns measured one day later (close of
  `week_start` to close of `week_end`), for strategies that trade with a
  one-day delay.

- Daily and monthly series are the returns of exactly the standard
  weekly portfolios (buy-and-hold within the week; daily returns
  compound to the weekly series; months are complete calendar months).

Valid combinations: the standard series is available weekly on all
calendars with lag 0 or 1, and daily and monthly on the `"sun"` calendar
with lag 0. All other series are weekly, `"sun"`, lag 0 only.

The standard is frozen until a versioned re-derivation is released.
Until then only `version = "latest"` exists; record
`attr(x, "published_at")` when you cite the data.

## See also

[`crypto_test_portfolios()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_test_portfolios.md)
for test assets.

## Examples

``` r
if (FALSE) { # \dontrun{
f <- crypto_factors()                       # weekly CoinGecko standard
attr(f, "published_at")                     # record for citation
crypto_factors("cmc", calendar = "wed", lag = 1)
crypto_factors(frequency = "monthly")
} # }
```
