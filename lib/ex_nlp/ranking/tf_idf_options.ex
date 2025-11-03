defmodule ExNlp.Ranking.TfIdfOptions do
  @moduledoc """
  Configuration options for TF-IDF calculation.
  """

  alias ExNlp.Ranking.ProcessingOptions

  defstruct [
    smooth_idf: false,
    sublinear_tf: false,
    normalize: nil,
    tf_variant: :normalized,
    idf_variant: :standard,
    processing: %ProcessingOptions{}
  ]

  @type t :: %__MODULE__{
    smooth_idf: boolean(),
    sublinear_tf: boolean(),
    normalize: :l2 | :l1 | nil,
    tf_variant: :normalized | :raw,
    idf_variant: :standard | :bm25,
    processing: ProcessingOptions.t()
  }

  @doc """
  Creates TF-IDF options from keyword list.

  ## Examples

      iex> opts = ExNlp.Ranking.TfIdfOptions.new(
      ...>   smooth_idf: true,
      ...>   sublinear_tf: true,
      ...>   tf_variant: :raw
      ...> )
      iex> opts.smooth_idf
      true
      iex> opts.tf_variant
      :raw
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    processing_opts = Keyword.take(opts, [
      :tokenizer, :stem, :language, :remove_stopwords, :stopword_language
    ])

    %__MODULE__{
      smooth_idf: Keyword.get(opts, :smooth_idf, false),
      sublinear_tf: Keyword.get(opts, :sublinear_tf, false),
      normalize: Keyword.get(opts, :normalize),
      tf_variant: Keyword.get(opts, :tf_variant, :normalized),
      idf_variant: Keyword.get(opts, :idf_variant, :standard),
      processing: ProcessingOptions.new(processing_opts)
    }
  end
end
