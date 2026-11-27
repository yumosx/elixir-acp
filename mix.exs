defmodule ElixirAcp.MixProject do
  use Mix.Project

  def project do
    [
      app: :elixir_acp,
      version: "0.1.0",
      elixir: "~> 1.15",
      start_permanent: Mix.env() == :prod,
      description: "Agent Client Protocol SDK for Elixir",
      deps: deps()
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {ElixirAcp.Application, []}
    ]
  end

  defp deps do
    [
      {:jason, "~> 1.4"}
    ]
  end
end
