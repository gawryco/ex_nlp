defmodule ExNlp.Ranking.ProcessingOptions do
  @moduledoc """
  Shared processing options for ranking algorithms.

  These options control how documents and queries are preprocessed
  before ranking calculations.
  """

  defstruct [
    tokenizer: nil,
    stem: false,
    language: :english,
    remove_stopwords: false,
    stopword_language: :english
  ]

  @type t :: %__MODULE__{
    tokenizer: (String.t() -> [String.t()]) | nil,
    stem: boolean(),
    language: atom(),
    remove_stopwords: boolean(),
    stopword_language: atom()
  }

  @doc """
  Creates processing options from keyword list.

  ## Examples

      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: true, language: :french)
      iex> opts.stem
      true
      iex> opts.language
      :french
  """
  @spec new(keyword()) :: t()
  def new(opts \\ []) do
    %__MODULE__{
      tokenizer: Keyword.get(opts, :tokenizer),
      stem: Keyword.get(opts, :stem, false),
      language: Keyword.get(opts, :language, :english),
      remove_stopwords: Keyword.get(opts, :remove_stopwords, false),
      stopword_language: Keyword.get(opts, :stopword_language, :english)
    }
  end

  @doc """
  Gets the tokenizer function, using default if not specified.
  """
  @spec get_tokenizer(t()) :: (String.t() -> [String.t()])
  def get_tokenizer(%__MODULE__{tokenizer: nil}) do
    &ExNlp.Tokenizer.word_tokenize/1
  end
  def get_tokenizer(%__MODULE__{tokenizer: tokenizer}), do: tokenizer

  @doc false
  @spec to_keyword(t()) :: keyword()
  def to_keyword(%__MODULE__{} = opts) do
    base = [
      stem: opts.stem,
      language: opts.language,
      remove_stopwords: opts.remove_stopwords,
      stopword_language: opts.stopword_language
    ]

    if opts.tokenizer do
      Keyword.put(base, :tokenizer, opts.tokenizer)
    else
      base
    end
  end
end
