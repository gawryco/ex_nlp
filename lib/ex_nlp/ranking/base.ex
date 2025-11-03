defmodule ExNlp.Ranking.Base do
  @moduledoc """
  Base module for ExNlp ranking algorithms, providing shared utilities.

  This module contains common functions used by both TF-IDF and BM25 implementations,
  such as token processing, stemming, stopword removal, and normalization.

  ## Vector Interface

  All ranking algorithms in `ExNlp.Ranking` use a unified vector representation:

  - **Token Vector**: `[String.t()]` - A list of processed token strings representing a document
  - **Document Collection**: `[[String.t()]]` - A list of token vectors representing multiple documents

  Both TF-IDF and BM25 provide two interfaces:
  1. **Standard interface**: Accepts strings or token lists, handles tokenization and processing
  2. **Token interface**: Accepts pre-processed token vectors (faster, skips tokenization)

  ### Examples

      # Standard interface (handles tokenization)
      ExNlp.Ranking.TfIdf.calculate("word", "document text", ["doc1", "doc2"])
      ExNlp.Ranking.Bm25.score(["doc1", "doc2"], "query text")

      # Token interface (uses pre-processed vectors)
      ExNlp.Ranking.TfIdf.calculate_from_tokens("word", ["doc", "text"], [["doc1"], ["doc2"]])
      ExNlp.Ranking.Bm25.score_from_tokens([["doc1"], ["doc2"]], ["query", "text"])
  """

  alias ExNlp.{Snowball, Stopwords, Normalize}
  alias ExNlp.Ranking.ProcessingOptions

  @typedoc """
  A token vector representing a single document.

  This is a list of processed token strings. Tokens should already be
  stemmed and filtered (stopwords removed) if those options were used.
  """
  @type token_vector :: [String.t()]

  @typedoc """
  A collection of token vectors representing multiple documents.
  """
  @type token_vector_collection :: [[String.t()]]

  @doc """
  Processes tokens by optionally removing stopwords and applying stemming.

  This function applies preprocessing transformations in order:
  1. Stopword removal (if enabled)
  2. Stemming (if enabled)

  ## Examples

      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: false, language: :english, remove_stopwords: false)
      iex> ExNlp.Ranking.Base.process_tokens(["the", "quick", "brown", "fox"], opts)
      ["the", "quick", "brown", "fox"]

      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: false, language: :english, remove_stopwords: false)
      iex> ExNlp.Ranking.Base.process_tokens(["the", "quick", "brown", "fox"], opts)
      ["the", "quick", "brown", "fox"]

      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: true, language: :english, remove_stopwords: false)
      iex> ExNlp.Ranking.Base.process_tokens(["running", "jumping"], opts)
      ["run", "jump"]
  """
  @spec process_tokens([String.t()], ProcessingOptions.t()) :: [String.t()]
  def process_tokens(tokens, %ProcessingOptions{} = opts) do
    tokens
    |> normalize_words(opts.language)
    |> maybe_remove_stopwords(opts.remove_stopwords, opts.stopword_language)
    |> maybe_stem(opts.stem, opts.language)
  end

  @doc """
  Optionally stems a single word or list of tokens.

  ## Examples

      iex> ExNlp.Ranking.Base.maybe_stem("running", true, :english)
      "run"

      iex> ExNlp.Ranking.Base.maybe_stem(["running", "jumping"], true, :english)
      ["run", "jump"]

      iex> ExNlp.Ranking.Base.maybe_stem("running", false, :english)
      "running"
  """
  @spec maybe_stem(String.t() | [String.t()], boolean(), atom()) :: String.t() | [String.t()]
  def maybe_stem(tokens, false, _language) when is_list(tokens), do: tokens
  def maybe_stem(word, false, _language) when is_binary(word), do: word

  def maybe_stem(tokens, true, language) when is_list(tokens) do
    Enum.map(tokens, fn token -> Snowball.stem(token, language) end)
  end

  def maybe_stem(word, true, language) when is_binary(word) do
    Snowball.stem(word, language)
  end

  def normalize_words(words, _language) when is_list(words) do
    Enum.map(words, &normalize_word/1)
  end

  def normalize_word(word) when is_binary(word) do
    Normalize.lowercase(word)
  end

  @doc """
  Optionally removes stopwords from a list of tokens.

  ## Examples

      iex> ExNlp.Ranking.Base.maybe_remove_stopwords(["the", "quick", "brown"], false, :english)
      ["the", "quick", "brown"]

      iex> ExNlp.Ranking.Base.maybe_remove_stopwords(["the", "quick", "brown"], true, :english)
      ["quick", "brown"]
  """
  @spec maybe_remove_stopwords([String.t()], boolean(), atom()) :: [String.t()]
  def maybe_remove_stopwords(tokens, false, _language), do: tokens

  def maybe_remove_stopwords(tokens, true, language) when is_list(tokens) do
    Stopwords.remove(tokens, language)
  end

  @doc """
  Normalizes a list of scores using L2 (Euclidean) norm.

  L2 normalization divides each score by the square root of the sum of squares,
  resulting in a unit vector.

  ## Examples

      iex> ExNlp.Ranking.Base.normalize_l2([3.0, 4.0])
      [0.6, 0.8]

      iex> ExNlp.Ranking.Base.normalize_l2([1.0, 2.0, 3.0])
      [0.2672612419124244, 0.5345224838248488, 0.8017837257372732]

      iex> ExNlp.Ranking.Base.normalize_l2([0.0, 0.0])
      [0.0, 0.0]
  """
  @spec normalize_l2([float()]) :: [float()]
  def normalize_l2(scores) when is_list(scores) do
    sum_squares = Enum.reduce(scores, 0.0, fn score, acc -> acc + score * score end)

    case sum_squares do
      sum when sum > 0.0 ->
        norm = :math.sqrt(sum)
        Enum.map(scores, fn score -> score / norm end)
      _ -> scores
    end
  end

  @doc """
  Normalizes a list of scores using L1 (Manhattan) norm.

  L1 normalization divides each score by the sum of all scores,
  resulting in scores that sum to 1.0 (probability distribution).

  ## Examples

      iex> ExNlp.Ranking.Base.normalize_l1([1.0, 2.0, 3.0])
      [0.16666666666666666, 0.3333333333333333, 0.5]

      iex> ExNlp.Ranking.Base.normalize_l1([2.0, 2.0])
      [0.5, 0.5]

      iex> ExNlp.Ranking.Base.normalize_l1([0.0, 0.0])
      [0.0, 0.0]
  """
  @spec normalize_l1([float()]) :: [float()]
  def normalize_l1(scores) when is_list(scores) do
    sum = Enum.sum(scores)

    case sum do
      s when s > 0.0 ->
        Enum.map(scores, fn score -> score / s end)
      _ -> scores
    end
  end

  @doc """
  Normalizes scores based on the specified method.

  ## Arguments

  - `scores` - List of numeric scores to normalize
  - `method` - Normalization method: `:l1`, `:l2`, or `nil` (no normalization)

  ## Examples

      iex> ExNlp.Ranking.Base.normalize([3.0, 4.0], :l2)
      [0.6, 0.8]

      iex> ExNlp.Ranking.Base.normalize([1.0, 2.0, 3.0], :l1)
      [0.16666666666666666, 0.3333333333333333, 0.5]

      iex> ExNlp.Ranking.Base.normalize([1.0, 2.0, 3.0], nil)
      [1.0, 2.0, 3.0]
  """
  @spec normalize([float()], :l1 | :l2 | nil) :: [float()]
  def normalize(scores, nil), do: scores
  def normalize(scores, :l1), do: normalize_l1(scores)
  def normalize(scores, :l2), do: normalize_l2(scores)

  @doc """
  Tokenizes and processes a document or token list.

  This is a convenience function that handles both string documents
  and pre-tokenized lists, applying tokenization and processing as needed.

  ## Arguments

  - `doc` - Document as a string or pre-tokenized list
  - `tokenizer` - Tokenizer function
  - `opts` - Processing options

  ## Examples

      iex> tokenizer = &ExNlp.Tokenizer.word_tokenize/1
      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: true, language: :english)
      iex> ExNlp.Ranking.Base.tokenize_and_process("running jumping", tokenizer, opts)
      ["run", "jump"]

      iex> tokenizer = &ExNlp.Tokenizer.word_tokenize/1
      iex> opts = ExNlp.Ranking.ProcessingOptions.new(stem: false)
      iex> ExNlp.Ranking.Base.tokenize_and_process(["running", "jumping"], tokenizer, opts)
      ["running", "jumping"]
  """
  @spec tokenize_and_process(String.t() | [String.t()], (String.t() -> [String.t()]), ProcessingOptions.t()) ::
          [String.t()]
  def tokenize_and_process(doc, tokenizer, %ProcessingOptions{} = opts) when is_binary(doc) do
    doc
    |> tokenizer.()
    |> process_tokens(opts)
  end

  def tokenize_and_process(tokens, _tokenizer, %ProcessingOptions{} = opts) when is_list(tokens) do
    process_tokens(tokens, opts)
  end
end
