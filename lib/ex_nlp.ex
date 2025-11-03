defmodule ExNlp do
  @moduledoc """
  ExNLP - An idiomatic Elixir library for Natural Language Processing.

  This library provides stemming algorithms and other NLP utilities,
  starting with the Snowball stemmer implementations.

  ## Quick Start

      iex> ExNlp.Snowball.stem("running", :english)
      "run"

      iex> ExNlp.Snowball.stem("caminando", :spanish)
      "camin"

  ## Supported Languages

  - English (Porter2 algorithm)
  - Portuguese
  - Spanish
  - French
  - German
  - Italian
  - Polish

  See the individual stemmer modules for more details.
  """

  @doc """
  Returns the version of ExNLP.
  """
  def version, do: "0.1.0"
end
