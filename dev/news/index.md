# Changelog

## crypto2 (development version)

- New
  [`crypto_factors()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_factors.md)
  downloads the Open Crypto Pricing factors (market, size, momentum,
  risk-free rate): weekly on eight week calendars and with a one-day
  implementation lag, daily and monthly, plus all-coin and Liu et
  al. (2022) series for comparison. The factors are read from the
  published CSV files, so they match the website exactly.
- New
  [`crypto_test_portfolios()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_test_portfolios.md)
  downloads the matching test assets: characteristic-sorted quintile and
  long-short portfolios, and 18 passive investable portfolios (needs
  ‘arrow’).
- New vignette
  [`vignette("factors")`](https://www.sebastianstoeckl.com/crypto2/dev/articles/factors.md),
  including a three-line alpha test.

## crypto2 3.0.1

- [`cg_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history.md)
  and
  [`cg_history_by_id()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history_by_id.md)
  take close, volume and market cap from CoinGecko’s website chart data
  for every quote currency. CoinGecko’s CSV export, previously used for
  USD, now redirects to a file covering one year only, so it is no
  longer used. A USD history now takes two requests per coin instead of
  one; coverage and values are unchanged.
- [`crypto_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_history.md)
  no longer loses data around holes in CMC’s data. CMC answers each
  request with the 400 data points before its end and, if one of them is
  missing, with nothing or only the part before the hole; a single
  missing hour (e.g. 2020-02-12 00:00 UTC, for all coins) thus dropped
  up to about 16 days of hourly data. Requests are now laid out exactly
  400 points apart, such a request is narrowed down to the hole, and the
  missing periods are reported in a warning and in
  `attr(result, "gaps")`.
- [`crypto_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_history.md)
  no longer returns duplicate rows. They appeared at the last request of
  a download, and at every request for `requestLimit` below 400 or for
  intervals other than `"1h"` and `"1d"`. `requestLimit` above 400 is
  now reduced to 400 instead of silently leaving gaps.
- [`crypto_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_history.md)
  puts data points that CMC labels with the time of the point before
  them back at their own time. The hourly 2022-10-01 01:00 UTC point of
  all coins came labelled 00:00, so 00:00 appeared twice and 01:00 was
  missing.
- Progress bars show the elapsed time without
  [`hms::as.hms()`](https://hms.tidyverse.org/reference/Deprecated.html),
  which hms 1.2.0 deprecated; the progress package called it and warned
  once per session.

## crypto2 3.0.0

CRAN release: 2026-10-08

A major release. crypto2 now draws on two sources: CoinMarketCap (the
`crypto_*` functions, as before) and CoinGecko (the new `cg_*`
functions), with a crosswalk that links the two id systems. Several
defaults of
[`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
change, so code that relied on them returns different (complete) data;
see “Breaking changes”.

### Breaking changes

- [`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
  defaults to `limit = NULL` (all coins) instead of `limit = 5000`
  ([\#26](https://github.com/sstoeckl/crypto2/issues/26)).
- [`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
  defaults to `quote = TRUE`: price, volume, market-cap and
  percent-change columns are returned unless `quote = FALSE`. They come
  with the same API response, so the default costs no extra requests.
- [`crypto_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_history.md)
  without `coin_list` selects from the full latest listing rather than
  its top 5,000.

### CoinGecko as a second source

New functions with the same column conventions as their `crypto_*`
counterparts, so downstream code consumes either tibble. No API key is
needed.

- [`cg_list()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_list.md)
  – coin universe; with `only_active = FALSE` it adds dead coins from
  [`cg_id_mapping()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_id_mapping.md).
- [`cg_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_listings.md)
  – current snapshot with every `/coins/markets` field (price, volume,
  24h range, price and market-cap changes, all-time high/low, ROI).
  CoinGecko’s free tier has no historical cross-section; snapshot this
  function periodically to build one. Wrapped, staked and bridged tokens
  are not listed by `/coins/markets`.
- [`cg_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history.md)
  and
  [`cg_history_by_id()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history_by_id.md)
  – daily close, volume and market cap for the full lifetime of each
  coin in any quote currency, from CoinGecko’s website chart data (in
  USD from its daily CSV export, one request per coin). Daily
  open/high/low are built from 4-hour candles and cover the last 30
  days; CoinGecko offers longer windows only as 4-day candles.
- [`cg_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_info.md)
  – coin metadata.
- [`cg_id_mapping()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_id_mapping.md)
  – archive of CoinGecko ids including dead coins, cached per session
  with a small bundled fallback.
- Dates follow the CMC / CRSP convention by default
  (`date_convention = "end_of_day"`): CoinGecko’s midnight-UTC ticks are
  labelled with the day that just ended, so `close[X] / close[X-1] - 1`
  is the return earned on date X. `date_convention = "raw"` keeps
  CoinGecko’s labels.
- The package never requires or sends an API key. HTTP 429 and transient
  408/502/503/504 responses are retried with backoff. Package options
  `crypto2.cg_sleep`, `crypto2.cg_wait`, `crypto2.cg_max_retries`,
  `crypto2.cg_top_n`, `crypto2.cg_what` and `crypto2.cg_vs_currency`
  tune rate limits, retries and streams.
- Opt-in fallback: with `options(crypto2.cg_api_fallback = TRUE)`,
  [`cg_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history.md)
  and
  [`cg_history_by_id()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history_by_id.md)
  fetch coins the website cannot serve from CoinGecko’s public API (no
  key), which covers only the last 365 days. Off by default; a call that
  falls back warns and records the coins in
  `attr(result, "cg_api_fallback")`.
  [`cg_list()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_list.md),
  [`cg_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_listings.md)
  and
  [`cg_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_info.md)
  use the public API (no key) directly.

### CMC-CoinGecko crosswalk

- New
  [`crypto_crosswalk()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_crosswalk.md)
  links CoinMarketCap ids to CoinGecko slugs and numeric ids, including
  dead coins, from the weekly Open Crypto Pricing crosswalk (Stoeckl &
  Pukrop 2026, <https://opencryptopricing.com>, CC BY 4.0). Pairs are
  matched on contracts, project links, name/symbol and slug and
  confirmed on both providers’ prices; `min_confidence` (high / medium /
  low) filters by match quality and `include_unmatched = TRUE` adds
  coins listed by one provider only. The file is cached per session;
  Parquet is used when `arrow` is installed, CSV otherwise.

### Bug fixes

- `crypto_listings(which = "historical")` returns all coins per day by
  default ([\#26](https://github.com/sstoeckl/crypto2/issues/26)).
- [`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
  handles days with an exact multiple of 5,000 coins
  ([\#27](https://github.com/sstoeckl/crypto2/issues/27)).
- [`crypto_global_quotes()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_global_quotes.md)
  returns the current metrics with the default `which = "latest"`
  ([\#28](https://github.com/sstoeckl/crypto2/issues/28)).
- [`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md)
  and
  [`exchange_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/exchange_info.md)
  keep an allowlist of known columns, so new fields in the CoinMarketCap
  response no longer break them.

### Robustness

- `crypto_listings(which = "historical")` fetches each day in pages of
  5,000; a day that fails after the retries is named in a warning, and a
  day that reaches an explicit `limit` is flagged.
- The `cg_*` functions warn with the page number when paging stops on a
  failed page, and
  [`cg_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history.md)
  /
  [`cg_history_by_id()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/cg_history_by_id.md)
  stop with an error when CoinGecko returns no series for any requested
  coin; partial failures name the affected coins.

### Vignettes

- [`vignette("coingecko-integration")`](https://www.sebastianstoeckl.com/crypto2/dev/articles/coingecko-integration.md)
  – walkthrough of the `cg_*` functions and a survivorship-bias-free
  price history in three lines.
- [`vignette("cg-vs-cmc")`](https://www.sebastianstoeckl.com/crypto2/dev/articles/cg-vs-cmc.md)
  – what each source delivers, matching coins with
  [`crypto_crosswalk()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_crosswalk.md),
  the date conventions, and a reconciliation of the CMC top 20 across
  both sources.
- [`vignette("coingecko-pro-backfill")`](https://www.sebastianstoeckl.com/crypto2/dev/articles/coingecko-pro-backfill.md)
  – optional one-shot recipes for a complete historic universe with a
  CoinGecko Pro key. The recipes live in the vignette only; the package
  itself never uses a key.

### Tests

- Offline tests with simulated API responses cover paging, retries,
  failure warnings, the CSV re-alignment, the API fallback and the
  crosswalk, and run on CRAN. Live tests (skipped on CRAN) reconcile BTC
  across both sources and fail when a CoinGecko endpoint is retired
  rather than skipping.
- A weekly GitHub Actions workflow (`endpoint-check`) calls every
  CoinMarketCap function and fetches every CoinGecko and Hugging Face
  source the package uses, checks the shape of each answer and fails
  when an endpoint is retired or its format changes. Run it locally with
  `Rscript .github/scripts/check_endpoints.R`.

## crypto2 2.0.5

CRAN release: 2025-09-11

Slight change in api call outcome needed another modification in
[`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md).

## crypto2 2.0.4

Slight change in api call outcome needed another modification in
[`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md).

## crypto2 2.0.3

CRAN release: 2024-10-11

Slight change in api call outcome needed another modification in
[`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md).
Also corrected one failing tests to not check time zones.

## crypto2 2.0.2

CRAN release: 2024-09-02

Slight change in api call outcome needed another modification in
[`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md).

## crypto2 2.0.1

CRAN release: 2024-07-03

Slight change in api call outcome needed a modification in
[`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md).

## crypto2 2.0.0

CRAN release: 2024-06-13

After a major change in the api structure of coinmarketcap.com, the
package had to be rewritten. As a result, many functions had to be
rewritten, because data was not available any more in a similar format
or with similar accuracy. Unfortunately, this will potentially break
many users implementations. Here is a detailed list of changes:

- [`crypto_list()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_list.md)
  has been modified and delivers the same data as before.
- [`exchange_list()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/exchange_list.md)
  has been modified and delivers the same data as before.
- [`fiat_list()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/fiat_list.md)
  has been modified and no longer delivers all available currencies and
  precious metals (therefore only USD and Bitcoin are available any
  more).
- [`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
  needed to be modified, as multiple base currencies are not available
  any more. Also some of the fields downloaded from CMC might have
  changed. It still retrieves the latest listings, the new listings as
  well as historical listings. The fields returned have somewhat
  slightly changed. Also, no sorting is available any more, so if you
  want to download the top x CCs by market cap, you have to download all
  CCs and then sort them in R.
- [`crypto_info()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_info.md)
  has been modified, as the data structure has changed. The fields
  returned have somewhat slightly changed.
- [`crypto_history()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_history.md)
  has been modified. It still retrieves all the OHLC history of all the
  coins, but is slower due to an increased number of necessary api
  calls. The number of available intervals is strongly limited, but
  hourly and daily data is still available. Currently only USD and BTC
  are available as quote currencies through this library.
- [`crypto_global_quotes()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_global_quotes.md)
  has been modified. It still produces a clear picture of the global
  market, but the data structure has somewhat slightly changed.

## crypto2 1.4.6

CRAN release: 2024-01-29

Added new options “sort” and “sort_dir” for
[`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
to allow for the sorting of results, which in combination with “limit”
allows, for example, to only download the top 100 CCs according to
market capitalization that were listed at a certain date. Correct
missing last_historical_data date conversion due to the now missing
field.

## crypto2 1.4.5

CRAN release: 2022-10-19

Added a new function
[`crypto_global_quotes()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_global_quotes.md)
which retrieves global aggregate market statistics for CMC. There also
were some bugs fixed.

## crypto2 1.4.4

CRAN release: 2022-07-18

A new function
[`crypto_listings()`](https://www.sebastianstoeckl.com/crypto2/dev/reference/crypto_listings.md)
is introduced to retrieve new/latest/historical listings and listing
information at CMC. The option `finalWait = TRUE` does not seem to be
necessary any more, also `sleep` can be set to ‘0’ seconds.

## crypto2 1.4.3

CRAN release: 2022-01-25

change limit==1 bug, add interval parameter (offered by pull-request),
also change the amount of id splits to allow for max url length 2000

## crypto2 1.4.2

CRAN release: 2022-01-11

Repaired the history retrieval due to the fact that one api call can
only retrieve 1000 data points. Therefore we have to call more often on
the api when retrieving the entire history.

## crypto2 1.4.1

Added and corrected a waiter function to wait an additional 60 seconds
after the end of the history command before another command could be
executed (to not accidentally retrieve the same outdated data). Fixed
the waiter.

## crypto2 1.4.0

CRAN release: 2022-01-10

Due to a change in the web-api of CMC we can only make one call to the
api per minute (else, it will just deliver the same output as for the
first call of the 60 seconds). To reduce the overhang, I have redesigned
the interfaces to retrieve as many ids from one api call as possible
(limited by the 2000 character limitation of the URL). We can set
`requestLimit` to increase/decrease the number of simultaneous ids that
are retrieved from CMC.

## crypto2 1.3.0

CRAN release: 2021-06-24

Rewrite of crypto_info and exchange_info to take similar input as
crypto_history. Also extensively updated readme.

## crypto2 1.2.1

Adapt spelling and ’’ for CRAN and explain why I have taken Jesse Vent
off the package authors (except function names everything else is new)

## crypto2 1.2.0

Add Exchange functions, delete unnecessary functions, update readme,
prepare for submission to cran

## crypto2 1.1.3.9000

- Corrected small error in crypto_info where non-existing slugs led to
  break of the code (because for some reason I stopped using
  “Insistent”)

## crypto2 1.1.3.9000

- Correct a glitch in the tag data, where now not enough group
  observations are available. Info I have therefore deleted.
- Corrected small error about empty list in coin_info

## crypto2 1.1.2.9000

- Added a `NEWS.md` file to track changes to the package.
- Deleted necessary API key from crypto_list(). Now we do not need an
  api key anymore
