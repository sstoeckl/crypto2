# Crypto factors and test portfolios

Open Crypto Pricing publishes weekly crypto factors and test portfolios,
built from both CoinGecko and CoinMarketCap data.
[`crypto_factors()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_factors.md)
and
[`crypto_test_portfolios()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_test_portfolios.md)
download them in one call each. They only read the published files and
compute nothing, so everyone who uses them works with the same numbers.
The output shown below is from the release of 1 December 2026.

## Factors: `crypto_factors()`

``` r

library(crypto2)

f <- crypto_factors("cg")              # weekly, CoinGecko, standard series
```

    ## Open Crypto Pricing factors (CC BY 4.0). Please cite: Stöckl & Pukrop (2026), opencryptopricing.com

``` r

tail(f, 3)
```

    ## # A tibble: 3 × 7
    ##   week_start week_end      CMKT     CSIZE     CMOM       RF n_coins
    ##   <date>     <date>       <dbl>     <dbl>    <dbl>    <dbl>   <int>
    ## 1 2026-11-09 2026-11-15 -0.124   0.0410    0.0107  0.000771    2307
    ## 2 2026-11-16 2026-11-22 -0.0619  0.000705  0.0424  0.000779    2195
    ## 3 2026-11-23 2026-11-29 -0.0195 -0.00216  -0.00777 0.000783    2094

``` r

#> # A tibble: 3 x 7
#>   week_start week_end      CMKT     CSIZE     CMOM       RF n_coins
#>   <date>     <date>       <dbl>     <dbl>    <dbl>    <dbl>   <int>
#> 1 2026-11-09 2026-11-15 -0.124   0.0410    0.0107  0.000771    2307
#> 2 2026-11-16 2026-11-22 -0.0619  0.000705  0.0424  0.000779    2195
#> 3 2026-11-23 2026-11-29 -0.0195 -0.00216  -0.00777 0.000783    2094
attr(f, "published_at")                # record this when you cite the data
```

    ## [1] "2026-12-01T16:05:19Z"

``` r

#> [1] "2026-12-01T16:05:19Z"
```

Returns are decimal; `CMKT` is in excess of the risk-free rate `RF`.
`CSIZE` and `CMOM` are `NA` in the early weeks, when there are too few
coins to sort.

Which series to use:

| Argument | Use |
|----|----|
| `series = "standard"` | the recommended benchmark (breakpoints within investable coins) |
| `series = "all"`, `"liu_all"`, `"liu_investable"` | replication and comparison (all-coin breakpoints; Liu et al. 2022) |
| `calendar = "sun"` … `"sat"` | 7-day weeks closing on that weekday; pick the one that matches your returns |
| `calendar = "sharp"` | Liu et al. weeks: January 1-7 is week 1 |
| `lag = 1` | same weeks, returns measured one day later, for strategies that trade with a one-day delay |
| `frequency = "daily"`, `"monthly"` | the standard weekly portfolios, measured daily or over calendar months |

The standard series is available weekly on all calendars with both lags;
the other combinations exist only weekly, on the `"sun"` calendar, with
lag 0. Other requests stop with a message saying so.

## Test portfolios: `crypto_test_portfolios()`

The test assets come in two types, both as long tibbles with both lags:

- `type = "characteristics"`: quintile portfolios (`q = 1` to `5`) and
  the long-short portfolio (`q = 0`) for 43 characteristics (41 for
  CoinMarketCap, which lacks the OHLC-based `spread` and `yzvola`),
  sorted within coins of at least \$100M (`eval = "inv100m"`) or \$1M
  (`"cap1m"`).
- `type = "passive"`: 18 passive investable portfolios, such as `btc`,
  `top10_vw` or `bitwise10_like`.

The files are parquet, so this function needs the `arrow` package.

## Testing a portfolio for alpha

Download, merge on `week_start`, regress:

``` r

p <- crypto_test_portfolios("cg", "passive") |> subset(index == "top10_ew" & lag == 0)
```

    ## Open Crypto Pricing test portfolios (CC BY 4.0). Please cite: Stöckl & Pukrop (2026), opencryptopricing.com

``` r

d <- merge(p, crypto_factors("cg"), by = "week_start")
round(coef(summary(lm(I(ret - RF) ~ CMKT + CSIZE + CMOM, data = d))), 4)
```

    ##             Estimate Std. Error t value Pr(>|t|)
    ## (Intercept)   0.0011     0.0018  0.6398   0.5226
    ## CMKT          1.0714     0.0182 58.7185   0.0000
    ## CSIZE         0.1690     0.0259  6.5213   0.0000
    ## CMOM         -0.0981     0.0199 -4.9350   0.0000

``` r

#>             Estimate Std. Error t value Pr(>|t|)
#> (Intercept)   0.0011     0.0018  0.6398   0.5226
#> CMKT          1.0714     0.0182 58.7185   0.0000
#> CSIZE         0.1690     0.0259  6.5213   0.0000
#> CMOM         -0.0981     0.0199 -4.9350   0.0000
```

The equal-weighted top 10 load on the market and on size, and earn no
alpha. Match the lag of the test portfolio to that of the factors
(`crypto_factors(lag = 1)` for `lag == 1`) and use the same calendar for
both.

The same works for all long-short portfolios at once:

``` r

ls <- crypto_test_portfolios("cg") |> subset(q == 0 & eval == "inv100m" & lag == 0)
d <- merge(ls, crypto_factors("cg"), by = "week_start")
alphas <- sapply(split(d, d$char), function(x)
  coef(summary(lm(ret ~ CMKT + CSIZE + CMOM, data = x)))[1, "t value"])
sum(abs(alphas) > 2)
```

    ## [1] 9

``` r

#> [1] 9
```

## Citation

Factors and test portfolios are published under CC BY 4.0. When you use
or redistribute them, cite Stoeckl & Pukrop (2026), Open Crypto Pricing,
<https://opencryptopricing.com>, together with the release time in
`attr(x, "published_at")`.
