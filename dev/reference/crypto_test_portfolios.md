# Open Crypto Pricing test portfolios

Downloads the weekly test assets of Open Crypto Pricing: quintile and
long-short portfolios sorted on coin characteristics, or passive
investable portfolios such as Bitcoin or the top-10 coins. Use them to
test asset-pricing models built on
[`crypto_factors()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_factors.md).
The function only downloads and tidies the published files; it computes
nothing.

## Usage

``` r
crypto_test_portfolios(
  source = c("cg", "cmc"),
  type = c("characteristics", "passive"),
  calendar = "sun",
  version = "latest",
  refresh = FALSE,
  quiet = FALSE
)
```

## Source

Stoeckl & Pukrop (2026), Open Crypto Pricing,
<https://opencryptopricing.com>. Licensed under CC BY 4.0.

## Arguments

- source:

  `"cg"` (CoinGecko, default) or `"cmc"` (CoinMarketCap).

- type:

  `"characteristics"` (default) or `"passive"`.

- calendar:

  Week calendar, one of `"sun"` (default), `"mon"`, `"tue"`, `"wed"`,
  `"thu"`, `"fri"`, `"sat"` or `"sharp"`.

- version:

  Data version; only `"latest"` for now.

- refresh:

  Download again even if the file is cached this session.

- quiet:

  Suppress the one-time citation message.

## Value

Long tibble of weekly decimal returns:

- week_start:

  First return date of the week (Date); the key to merge with
  [`crypto_factors()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_factors.md).

- char:

  Characteristics: the sorting characteristic.

- q:

  Characteristics: `0` for the long-short portfolio, `1` to `5` for the
  quintiles.

- eval:

  Characteristics: `"inv100m"` (sorted within coins of at least \$100M)
  or `"cap1m"` (at least \$1M).

- index:

  Passive: the portfolio, e.g. `"btc"`, `"top10_vw"`, `"bitwise10_like"`
  (18 in total).

- lag:

  Implementation lag, `0` or `1`.

- ret:

  Return of the week.

- n:

  Number of coins in the portfolio.

- source, calendar:

  As requested.

Attributes `source`, `type`, `calendar`, `version` and `url`.

## Details

The files are parquet only, so the `arrow` package is required. A file
is downloaded once per session and cached in
[`tempdir()`](https://rdrr.io/r/base/tempfile.html); if the download
fails, the function stops.

Characteristic portfolios cover 43 characteristics (41 for
CoinMarketCap: no OHLC-based `spread`, `yzvola`); the evaluation in
Stoeckl & Pukrop (2026) uses 37 of them. Both lags are included in the
`lag` column; see
[`crypto_factors()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_factors.md)
for what `lag = 1` means.

## Examples

``` r
if (FALSE) { # \dontrun{
# alpha of the equal-weighted top-10 portfolio
f <- crypto_factors("cg")
p <- crypto_test_portfolios("cg", "passive")
p <- p[p$index == "top10_ew" & p$lag == 0, ]
d <- merge(p, f, by = "week_start")
summary(lm(I(ret - RF) ~ CMKT + CSIZE + CMOM, data = d))
} # }
```
