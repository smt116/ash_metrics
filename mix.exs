defmodule AshMetrics.MixProject do
  use Mix.Project

  @description "Declarative business metrics DSL for Ash resources, compiled to Telemetry.Metrics definitions."
  @version "0.6.0"
  @source_url "https://github.com/smt116/ash_metrics"

  def project do
    [
      app: :ash_metrics,
      version: @version,
      description: @description,
      name: "AshMetrics",
      source_url: @source_url,
      homepage_url: @source_url,
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      preferred_cli_env: ["test.integration": :test],
      package: package(),
      docs: docs(),
      usage_rules: usage_rules(),
      dialyzer: [
        plt_core_path: "priv/plts",
        plt_file: {:no_warn, "priv/plts/ash_metrics.plt"},
        # `:ex_unit` is needed by `AshMetrics.Test`, which ships in `lib` so
        # that consumers can use it, but only ever runs under ExUnit.
        plt_add_apps: [:ex_unit, :mix]
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_env), do: ["lib"]

  defp package do
    [
      licenses: ["MIT"],
      maintainers: ["Maciej Malecki"],
      links: %{
        "GitHub" => @source_url,
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md"
      },
      files: ~w(lib documentation usage-rules.md usage-rules .formatter.exs
                mix.exs README.md LICENSE CHANGELOG.md)
    ]
  end

  defp docs do
    [
      main: "readme",
      source_url: @source_url,
      source_ref: "v#{@version}",
      extras: [
        "README.md",
        "documentation/dsls/DSL-AshMetrics.md",
        "CHANGELOG.md"
      ],
      groups_for_extras: [
        DSL: ~r"documentation/dsls"
      ],
      groups_for_modules: [
        "Extension & API": [
          AshMetrics,
          AshMetrics.Config,
          AshMetrics.Dsl,
          AshMetrics.Dsl.Counter,
          AshMetrics.Dsl.Distribution,
          AshMetrics.Dsl.Gauge,
          AshMetrics.Dsl.Tags,
          AshMetrics.Gauge.Runner,
          AshMetrics.Info,
          AshMetrics.Supervisor,
          AshMetrics.Verifiers.VerifyChanges,
          AshMetrics.Verifiers.VerifyMetrics,
          AshMetrics.Verifiers.VerifyPrefix,
          AshMetrics.Verifiers.VerifyTenantSource
        ],
        "Action changes": [
          AshMetrics.Changes.IncrementOnChange,
          AshMetrics.Changes.IncrementOnWrite,
          AshMetrics.Changes.ObserveElapsed,
          AshMetrics.Changes.TagLoadError
        ],
        Behaviours: [
          AshMetrics.Backend,
          AshMetrics.Gauge.Strategy,
          AshMetrics.NameBuilder,
          AshMetrics.Poller,
          AshMetrics.TagExtractor,
          AshMetrics.TenantSource
        ],
        Defaults: [
          AshMetrics.Backend.Noop,
          AshMetrics.Backend.Otel,
          AshMetrics.Gauge.Strategy.Count,
          AshMetrics.Gauge.Strategy.OldestAge,
          AshMetrics.Gauge.Strategy.Postgres.Count,
          AshMetrics.Gauge.Strategy.Postgres.OldestAge,
          AshMetrics.Gauge.Strategy.Postgres.Transformer,
          AshMetrics.NameBuilder.Default,
          AshMetrics.Poller.AshOban,
          AshMetrics.Poller.AshOban.Cron,
          AshMetrics.Poller.AshOban.Emit,
          AshMetrics.Poller.AshOban.Memory,
          AshMetrics.Poller.AshOban.Transformer,
          AshMetrics.Poller.GenServer,
          AshMetrics.TagExtractor.Default
        ],
        Testing: [
          AshMetrics.Backend.Test,
          AshMetrics.Test
        ],
        "Mix tasks": [
          Mix.Tasks.AshMetrics.Install
        ]
      ],
      formatters: ["html"]
    ]
  end

  # Read by `mix usage_rules.sync`, which rewrites the managed block at the end
  # of `CLAUDE.md`.
  defp usage_rules do
    [
      file: "CLAUDE.md",
      usage_rules: [
        {:ash, sub_rules: :all, link: :markdown},
        {:spark, link: :markdown},
        {:ash_oban, sub_rules: :all, link: :markdown},
        {:ash_postgres, sub_rules: [], link: :markdown},
        {:igniter, link: :markdown}
      ]
    ]
  end

  defp aliases do
    [
      "spark.cheat_sheets": "spark.cheat_sheets --extensions AshMetrics",
      docs: ["spark.cheat_sheets", "docs", "spark.replace_doc_links"],
      # `mix test` never touches a database. The tests that do are tagged
      # `:postgres`, excluded by default, and run by this alias against the
      # container in `docker-compose.yml`.
      "test.integration": [
        "ecto.create --quiet",
        "ecto.migrate --quiet",
        "test --include postgres"
      ]
    ]
  end

  defp deps do
    [
      {:ash, "~> 3.32"},
      {:spark, "~> 2.6"},
      {:splode, "~> 0.3"},
      {:telemetry, "~> 1.0"},
      {:telemetry_metrics, "~> 1.0"},
      # Needed only by `AshMetrics.Poller.AshOban`, which is not the default
      # poller. An application that polls from a timer never loads it.
      {:ash_oban, "~> 0.8", optional: true},
      # Needed only by `AshMetrics.Backend.Otel`, which creates OpenTelemetry
      # observable gauges through `:otel_meter`. An application that exports
      # through any other reporter never loads it.
      {:opentelemetry_api_experimental, "~> 0.6", optional: true},
      # The `Telemetry.Metrics` bridge `AshMetrics.Backend.Otel` adapts the
      # metric definitions for. Never called from this package.
      {:otel_telemetry_metrics, "~> 0.1", optional: true},
      # Needed only by `AshMetrics.Gauge.Strategy.Postgres.Count` and
      # `AshMetrics.Gauge.Strategy.Postgres.OldestAge`, which a gauge selects
      # by name, and by the Postgres integration suite. An application on any
      # other data layer never loads it.
      {:ash_postgres, "~> 2.13", optional: true},
      # Required by the Spark.Formatter plugin in .formatter.exs and by
      # Igniter. Optional, and not restricted to an environment, because
      # Igniter depends on it unconditionally.
      {:sourceror, "~> 1.7", optional: true},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:usage_rules, "~> 1.2", only: :dev, runtime: false},
      # Needed by `mix ash_metrics.install`, which a consumer runs through
      # `mix igniter.install ash_metrics`, and by the `spark.cheat_sheets`
      # task used to build the DSL reference. Optional, so that an
      # application which never runs the installer does not pull it in.
      {:igniter, "~> 0.6", optional: true}
    ]
  end
end
