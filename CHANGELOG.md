# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.7.0] - 2026-12-14

### Added

- `mix ash_metrics.install` prints how to select
  `AshMetrics.Gauge.Strategy.Postgres.Count` and
  `AshMetrics.Gauge.Strategy.Postgres.OldestAge` when the application depends
  on `ash_postgres`.

### Changed

- The package requires Ash 3.32 or later and Spark 2.6 or later.

## [0.6.0] - 2026-10-05

### Added

- `AshMetrics.Changes.IncrementOnChange`,
  `AshMetrics.Changes.IncrementOnWrite` and
  `AshMetrics.Changes.ObserveElapsed` read a tag that names a calculation or
  an aggregate of the resource, loading it for every record they emit for
  with `authorize?: false` and the changeset's tenant. A metric whose tags
  name none loads nothing. A load that fails is logged, except while a
  transaction is open, which it rolls back with the new
  `AshMetrics.Changes.TagLoadError`.
- `AshMetrics.Verifiers.VerifyMetrics` accepts a calculation or an aggregate
  as a tag without a path and as the first segment of a `path:`, and a path
  descends into a calculation returning an embedded resource.
  `AshMetrics.Verifiers.VerifyChanges` accepts a closed tag naming a
  calculation or an aggregate.
- A gauge's `strategy:` accepts `{module, options}`, with `options` a
  keyword list. The options are stored on the gauge as `strategy_opts`,
  which is `[]` for a strategy declared without them.
- `c:AshMetrics.Gauge.Strategy.verify/2`, an optional callback with which a
  strategy checks a gauge and its resource while the resource compiles.
  `AshMetrics.Verifiers.VerifyMetrics` reports a rejection as a compiler
  warning at the gauge. `AshMetrics.Gauge.Strategy.Count` implements it and
  rejects any option.
- `AshMetrics.Gauge.Strategy.OldestAge`, a gauge strategy reporting the
  whole seconds since the oldest matching row of each group, measured from
  `inserted_at` or from the timestamp attribute named by its `attribute:`
  option, with the queries `AshMetrics.Gauge.Strategy.Count` runs.
- `AshMetrics.Gauge.Strategy.Postgres.Count`, a gauge strategy for
  `AshPostgres.DataLayer` resources that returns what
  `AshMetrics.Gauge.Strategy.Count` returns from one `GROUP BY` query per
  poll, and `AshMetrics.Gauge.Strategy.Postgres.OldestAge`, its counterpart
  for `AshMetrics.Gauge.Strategy.OldestAge`. `ash_postgres` becomes an
  optional dependency, needed only by these two strategies; a resource
  selecting either without the dependency fails to compile.

### Changed

- An open tag naming a calculation or an aggregate, which compiled cleanly
  and was left off the emission, is now loaded and carried by the action
  changes, once for every record they emit for; a load that fails while a
  transaction is open rolls that transaction back.
- `AshMetrics.Verifiers.VerifyMetrics` rejects a tag, or the start of a
  `path:`, naming a calculation with an argument that is `allow_nil? false`
  and has no default or naming a `list` aggregate, and a tag without a path
  naming a calculation or an aggregate whose type is a list, a map, a struct
  or an embedded resource. A declaration that compiled cleanly may now emit
  a compiler warning.
- `AshMetrics.Verifiers.VerifyChanges` rejects an action change on a destroy
  action that is not `soft? true` whose metric reads a tag from a calculation
  or an aggregate. A declaration that compiled cleanly may now emit a
  compiler warning.
- `AshMetrics.Verifiers.VerifyMetrics` rejects a tag without a path that
  names an attribute whose type is a list, as it already rejected one naming
  a map or an embedded resource. It also rejects a tag without a path naming,
  and a `path:` ending at, an attribute, a calculation or an aggregate whose
  type is `Ash.Type.Union` or `Ash.Type.Tuple`. A declaration that compiled
  cleanly may now emit a compiler warning.

### Fixed

- `AshMetrics.Gauge.Strategy.Count` reports each group of a grouped gauge
  once when the resource's primary read action is distinct. It reported a
  group once per value of the fields that action is distinct on, and the
  group's count was emitted that many times.
- `AshMetrics.Verifiers.VerifyMetrics` rejects a gauge whose `strategy:`
  names a module that cannot be loaded or does not define `compute/3`. Such
  a gauge compiled without a warning and failed on every poll.

## [0.5.0] - 2026-10-01

### Added

- `AshMetrics.Test.allow/1` and `AshMetrics.Backend.Test.allow/2`, which make
  the emissions of another process, and of the processes whose `$callers`
  include it, count as the test's.
- A `shared:` option on `use AshMetrics.Test` and
  `AshMetrics.Backend.Test.attach/3` that forwards every emission from any
  process, as every attachment did before. A module using it must be
  `async: false`.

### Changed

- **Breaking.** `use AshMetrics.Test` and `AshMetrics.Backend.Test.attach/3`
  forward only the emissions of processes the test owns: the test process,
  the processes allowed for it, and those whose `$callers` include either.
  Test modules using the assertions can be `async: true`. An emission from
  any other process, such as a supervised poller, is dropped; pass the
  process to `AshMetrics.Test.allow/1` or use `shared: true`.

## [0.4.1] - 2026-09-29

### Fixed

- `AshMetrics.Changes.IncrementOnChange`,
  `AshMetrics.Changes.IncrementOnWrite` and
  `AshMetrics.Changes.ObserveElapsed` log any exception, throw or exit
  while emitting, such as one from a failing `AshMetrics.TagExtractor`, and
  leave the action's result alone. Only an `ArgumentError` was logged
  before; anything else failed the action.
- An action whose changeset is built inside an open transaction, such as one
  called from another action's hook, no longer makes Ash log its warning
  about `after_transaction` hooks running inside a transaction. There, an
  action that fails in a later `after_action` hook now still emits; see
  `AshMetrics.Changes.IncrementOnChange`.

## [0.4.0] - 2026-09-19

### Added

- A path on a `counter`'s or a `distribution`'s tag, written
  `state: [path: [:location, :state]]` and optionally carrying `values:` to
  close the tag as well. `AshMetrics.Changes.IncrementOnChange`,
  `AshMetrics.Changes.IncrementOnWrite` and
  `AshMetrics.Changes.ObserveElapsed` read the tag's value from the record
  they wrote by descending it through the path's embedded attributes, and
  leave the tag off the emission when a segment is `nil`. A verifier walks
  the path against the resource's attributes while it compiles. A call site
  passing that tag by hand passes the value itself, as for any other tag.
- A verifier rejection of a tag that declares no path and names an attribute
  whose type is an embedded resource, a map, a struct or a keyword list. The
  action changes can only read a single value off the record, so such a tag
  never reached an emission. This is a new compiler warning on a declaration
  that used to pass: give the tag a `path:` into that attribute, or name the
  value a call site passes instead.
- `suffix:` on a `distribution`, the last segment of its metric name.
  `AshMetrics.Dsl.Distribution.default_suffix/1` derives it from the declared
  `unit` when it is absent, and a verifier rejects a suffix that is empty or
  holds a dot.
- `usage-rules.md` and `usage-rules/`, rules for an agent writing code with
  AshMetrics: declaring metrics, emitting them, gauges, pollers and
  backends, configuration and testing. They ship in the package, so a
  consuming application folds them into its own rules file with
  `mix usage_rules.sync`, naming `ash_metrics:all` for every topic or
  `ash_metrics:emitting` for one of them.

### Changed

- The action changes no longer carry a tag whose value on the record is a map
  or a struct. A datetime attribute declared as a tag was emitted as the
  `DateTime` itself and is now left off; a call site may still pass any value
  for that tag by hand.
- A distribution whose `unit` is neither a time unit nor a byte unit is now
  named `.value`, where it was named `.duration`. A distribution declaring a
  time unit or a conversion tuple keeps `.duration`, and one declaring
  `:byte`, `:kilobyte` or `:megabyte` is now named `.bytes`. Declare
  `suffix: :duration` to keep the old name of a metric already shipped.
- `time_unit?/1` now lives on `AshMetrics.Dsl.Distribution`, alongside
  `time_units/0`, rather than on `AshMetrics.Changes.ObserveElapsed`.

## [0.3.0] - 2026-09-19

### Added

- `c:AshMetrics.Backend.report_gauge/3`, an optional callback that takes the
  result of every successful poll of a gauge in place of the `:telemetry`
  events `AshMetrics.Gauge.Runner.emit/3` would execute. A failed poll
  reports nothing, and no group is zeroed on the backend's behalf.
- `AshMetrics.Backend.reports_gauges?/0`, which says whether the configured
  backend implements that callback.

### Changed

- `AshMetrics.Backend.Otel` exports the values the configured
  `AshMetrics.Poller` reports rather than counting a gauge when the collector
  asks for one. Its observable gauges serve the last report for twice the
  gauge's period, and the SDK exports no series for a gauge from a node that
  has not been reported to. With `AshMetrics.Poller.AshOban` the cluster
  therefore exports one series per gauge from one query per period, and with
  the timer poller one of each per node. An application selecting this
  backend must now let the pollers run.

### Removed

- `polls_gauges?/0` on `AshMetrics.Backend`, both the callback and the helper.
  `AshMetrics.child_specs/1` starts the pollers whenever polling is on,
  whatever the backend is.
- `otel_timeout/0` on `AshMetrics.Config`, and the `timeout` key of
  `config :ash_metrics, AshMetrics.Backend.Otel`, which counts nothing on
  demand any more.

## [0.2.0] - 2026-09-19

### Added

- `poll`, a runtime configuration key that keeps the gauge pollers from
  starting without changing which poller a resource compiles with. It can
  also be passed to `AshMetrics.Supervisor`. `mix ash_metrics.install` writes
  `poll: false` to `config/test.exs`.
- `mix ash_metrics.install` now prints how to select
  `AshMetrics.Poller.AshOban` when the application depends on `ash_oban`. It
  is a notice only; nothing is written to the configuration for it.
- `AshMetrics.Backend.Otel`, for an application exporting through
  OpenTelemetry with the `otel_telemetry_metrics` bridge. It drops the
  gauges' last-value definitions, which the bridge rejects, carries a
  distribution's declared buckets on as the histogram's bucket boundaries,
  and reports the gauges as OpenTelemetry observable gauges counted on
  demand, each count bounded by a configurable `timeout`. It needs the new
  optional dependency `opentelemetry_api_experimental`.
  `mix ash_metrics.install` prints how to select it when the application
  depends on the bridge.
- `polls_gauges?/0` on `AshMetrics.Backend`, an optional callback with which a
  backend declares that it reports the gauges itself. `AshMetrics.child_specs/1`
  then starts no gauge poller, whatever its `:poll` option says.
- `AshMetrics.Gauge.Runner.poll/2`, which computes one gauge's value per group
  without emitting anything. `emit/3` is unchanged.
- `AshMetrics.increment_on_write/2`, which counts every write of an attribute
  rather than every change of it, and runs atomically. The action keeps
  `require_atomic? true` and `Ash.bulk_update/4` needs no `strategy: :stream`.

### Changed

- `AshMetrics.observe_elapsed/2` now runs atomically, so an action carrying it
  no longer needs `require_atomic? false`. A `where:` whose condition reads an
  attribute still does.

## [0.1.0] - 2026-09-18

### Added

- A `metrics do` block on an Ash resource, declaring `counter`, `gauge` and
  `distribution` metrics that compile to `Telemetry.Metrics` definitions for
  the host application's own reporter. The declarations are verified while the
  resource compiles. A counter's or a distribution's tag is either open or
  closed to an enumerated set of values.
- An emission API, `AshMetrics.increment/3` and `AshMetrics.observe/4`, which
  validates the metric, the tag keys and the values of the closed tags at the
  call site.
- `AshMetrics.increment_on_change/2` and `AshMetrics.observe_elapsed/2`, two
  `Ash.Resource.Change` builders that emit a counter or a distribution from
  the action that writes the fact, after the transaction and only when it
  succeeded. Neither runs atomically, so the action needs
  `require_atomic? false`.
- Configurable metric naming, tag extraction, gauge computation and reporter
  wiring, through the `AshMetrics.NameBuilder`, `AshMetrics.TagExtractor`,
  `AshMetrics.Gauge.Strategy` and `AshMetrics.Backend` behaviours, each with a
  default implementation.
- Two gauge pollers, selectable per application or per resource:
  `AshMetrics.Poller.GenServer` on a timer, and `AshMetrics.Poller.AshOban` on
  Oban's cron. `AshMetrics.Poller` is the behaviour for anything else.
- Multitenant gauges, polled per tenant through an
  `AshMetrics.TenantSource` where Ash will not read without a tenant.
- `use AshMetrics.Test`, with `assert_metric_emitted/2` and
  `refute_metric_emitted/2`.
- `mix ash_metrics.install`, an Igniter task run as
  `mix igniter.install ash_metrics`, which writes the configuration and wires
  the metrics into the host application's reporter and supervision tree.

[Unreleased]: https://github.com/smt116/ash_metrics/compare/v0.7.0...HEAD
[0.7.0]: https://github.com/smt116/ash_metrics/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/smt116/ash_metrics/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/smt116/ash_metrics/compare/v0.4.1...v0.5.0
[0.4.1]: https://github.com/smt116/ash_metrics/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/smt116/ash_metrics/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/smt116/ash_metrics/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/smt116/ash_metrics/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/smt116/ash_metrics/releases/tag/v0.1.0
