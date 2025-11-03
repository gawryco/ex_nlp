defmodule ExNlp.Ranking.Bm25Options do
  @moduledoc """
  Configuration options for BM25 ranking algorithm.
  """

  alias ExNlp.Ranking.ProcessingOptions

  defstruct [
    k1: 1.2,
    b: 0.75,
    processing: %ProcessingOptions{}
  ]

  @type t :: %__MODULE__{
    k1: float(),
    b: float(),
    processing: ProcessingOptions.t()
  }

  @doc """
  Creates BM25 options from keyword list.

  Processing options can be specified directly and will be merged.

  ## Examples

      # Simple usage
      iex> opts = ExNlp.Ranking.Bm25Options.new(k1: 1.5, b: 0.8)
      iex> opts.k1
      1.5

      # With processing options
      iex> opts = ExNlp.Ranking.Bm25Options.new(
      ...>   k1: 1.5,
      ...>   stem: true,
      ...>   language: :french,
      ...>   remove_stopwords: true
      ...> )
      iex> opts.processing.stem
      true
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    processing_opts = Keyword.take(opts, [
      :tokenizer, :stem, :language, :remove_stopwords, :stopword_language
    ])

    %__MODULE__{
      k1: Keyword.get(opts, :k1, 1.2),
      b: Keyword.get(opts, :b, 0.75),
      processing: ProcessingOptions.new(processing_opts)
    }
  end

  @doc """
  Merges options, with new options taking precedence.
  """
  @spec merge(t(), keyword()) :: t()
  def merge(%__MODULE__{} = existing, opts) do
    existing_opts = to_keyword(existing)
    Keyword.merge(existing_opts, opts) |> new()
  end

  defp to_keyword(%__MODULE__{} = opts) do
    [
      k1: opts.k1,
      b: opts.b
    ] ++ ProcessingOptions.to_keyword(opts.processing)
  end
end
