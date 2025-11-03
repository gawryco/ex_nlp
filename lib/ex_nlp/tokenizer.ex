defmodule ExNlp.Tokenizer do
  @moduledoc """
  Unified API for text tokenization, inspired by NLTK's tokenization package.

  This module provides convenient top-level functions for common tokenization tasks,
  similar to NLTK's `word_tokenize()`, `wordpunct_tokenize()`, etc.

  For more control, use the specific tokenizer modules directly:
  - `ExNlp.Tokenizer.Standard` - Standard word tokenizer
  - `ExNlp.Tokenizer.Whitespace` - Whitespace-only tokenizer
  - `ExNlp.Tokenizer.Regex` - Regex-based tokenizer
  - `ExNlp.Tokenizer.Ngram` - Character n-gram tokenizer
  - `ExNlp.Tokenizer.Keyword` - Keyword (whole-text) tokenizer

  ## Examples

      # Quick tokenization - returns just text strings (like NLTK)
      iex> ExNlp.Tokenizer.word_tokenize("Hello, world!")
      ["Hello", "world"]

      # Full tokenization - returns tokens with offsets
      iex> ExNlp.Tokenizer.tokenize("Hello, world!")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 7, end_offset: 12}
      ]

      # Get spans (offsets) like NLTK's span_tokenize
      iex> ExNlp.Tokenizer.span_tokenize("Hello, world!")
      [{0, 5}, {7, 12}]

      # Use specific tokenizers
      iex> ExNlp.Tokenizer.Whitespace.tokenize("Hello, world!")
      [
        %ExNlp.Token{text: "Hello,", position: 0, start_offset: 0, end_offset: 6},
        %ExNlp.Token{text: "world!", position: 1, start_offset: 7, end_offset: 13}
      ]

  Reference: https://www.nltk.org/api/nltk.tokenize.html
  """

  alias ExNlp.Tokenizer.{Base, Standard, Whitespace, Regex, Ngram, Keyword}

  @type token :: Base.token()
  @type span :: Base.span()

  @doc """
  Tokenizes text using the standard tokenizer (default).

  Similar to NLTK's `word_tokenize()` - splits on whitespace and punctuation,
  converting to lowercase. This is the recommended general-purpose tokenizer.

  ## Examples

      iex> ExNlp.Tokenizer.tokenize("Hello, world!")
      [
        %ExNlp.Token{text: "Hello", position: 0, start_offset: 0, end_offset: 5},
        %ExNlp.Token{text: "world", position: 1, start_offset: 7, end_offset: 12}
      ]
  """
  @spec tokenize(String.t()) :: [token()]
  def tokenize(text), do: Regex.tokenize(text, ~r/\w+/)

  @doc """
  Tokenizes text and returns just the text strings (no offsets).

  Similar to NLTK's `word_tokenize()` function which returns a list of strings.
  This is a convenience wrapper around `tokenize/1`.

  ## Examples

      iex> ExNlp.Tokenizer.word_tokenize("Hello, world!")
      ["Hello", "world"]
  """
  @spec word_tokenize(String.t()) :: [String.t()]
  def word_tokenize(text) do
    Standard.tokenize_text(text)
  end

  @doc """
  Returns spans (start_offset, end_offset) for tokens.

  Similar to NLTK's `span_tokenize()` method. Useful for aligning tokens
  with the original text.

  ## Examples

      iex> ExNlp.Tokenizer.span_tokenize("Hello, world!")
      [{0, 5}, {7, 12}]
  """
  @spec span_tokenize(String.t()) :: [span()]
  def span_tokenize(text), do: Standard.span_tokenize(text)

  @doc """
  Tokenizes text using whitespace-only tokenizer.

  Preserves punctuation within tokens. Similar to NLTK's `WhitespaceTokenizer`.

  ## Examples

      iex> ExNlp.Tokenizer.wordpunct_tokenize("Hello, world!")
      ["Hello,", "world!"]
  """
  @spec wordpunct_tokenize(String.t()) :: [String.t()]
  def wordpunct_tokenize(text) do
    Whitespace.tokenize_text(text)
  end

  @doc """
  Tokenizes text using a regex pattern.

  Similar to NLTK's `regexp_tokenize()` function.

  ## Examples

      iex> ExNlp.Tokenizer.regexp_tokenize("Hello123 world456", "\\\\w+")
      ["Hello123", "world456"]

      iex> ExNlp.Tokenizer.regexp_tokenize("abc def ghi", "[a-c]+")
      ["abc"]
  """
  @spec regexp_tokenize(String.t(), Regex.t() | String.t()) :: [String.t()]
  def regexp_tokenize(text, pattern) do
    Regex.tokenize_text(text, pattern)
  end

  # Backwards compatibility aliases

  @doc """
  Tokenizes using standard tokenizer.
  """
  @spec standard(String.t()) :: [token()]
  def standard(text), do: Standard.tokenize(text)

  @doc """
  Tokenizes using whitespace tokenizer.
  """
  @spec whitespace(String.t()) :: [token()]
  def whitespace(text), do: Whitespace.tokenize(text)

  @doc """
  Tokenizes using keyword tokenizer (treats entire input as single token).
  """
  @spec keyword(String.t()) :: [token()]
  def keyword(text), do: Keyword.tokenize(text)

  @doc """
  Tokenizes using keyword tokenizer and returns just the text string.
  """
  @spec keyword_text(String.t()) :: [String.t()]
  def keyword_text(text), do: Keyword.tokenize_text(text)

  @doc """
  Tokenizes using n-gram tokenizer.

  ## Arguments

  - `text` - The text to tokenize
  - `min_gram` - Minimum n-gram size (default: 2)
  - `max_gram` - Maximum n-gram size (default: 3)
  """
  @spec ngram(String.t(), pos_integer(), pos_integer()) :: [token()]
  def ngram(text, min_gram \\ 2, max_gram \\ 3),
    do: Ngram.tokenize(text, min_gram, max_gram)

  @doc """
  Tokenizes using n-gram tokenizer and returns just the text strings.

  ## Arguments

  - `text` - The text to tokenize
  - `min_gram` - Minimum n-gram size (default: 2)
  - `max_gram` - Maximum n-gram size (default: 3)
  """
  @spec ngram_text(String.t(), pos_integer(), pos_integer()) :: [String.t()]
  def ngram_text(text, min_gram \\ 2, max_gram \\ 3),
    do: Ngram.tokenize_text(text, min_gram, max_gram)

  @doc """
  Tokenizes using regex tokenizer.

  ## Arguments

  - `text` - The text to tokenize
  - `pattern` - A regex pattern or string to match tokens
  """
  @spec regex(String.t(), Regex.t() | String.t()) :: [token()]
  def regex(text, pattern), do: Regex.tokenize(text, pattern)
end
