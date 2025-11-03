defmodule ExNlp.Snowball do
  @moduledoc """
  Unified interface for Snowball stemming algorithms.

  This module provides a consistent API for stemming words across multiple languages.

  ## Supported Languages

  - `:english` - English stemming using Porter2 algorithm
  - `:spanish` - Spanish stemming
  - `:portuguese` - Portuguese stemming
  - `:french` - French stemming
  - `:german` - German stemming
  - `:italian` - Italian stemming
  - `:polish` - Polish stemming

  ## Examples

      iex> ExNlp.Snowball.stem("running", :english)
      "run"

      iex> ExNlp.Snowball.stem("caminando", :spanish)
      "camin"

      iex> ExNlp.Snowball.stem("the", :english, ignore_stopwords: true)
      "the"

      iex> ExNlp.Snowball.stem("running", :english, ignore_stopwords: false)
      "run"
  """

  @supported_languages [
    :english,
    :spanish,
    :portuguese,
    :french,
    :german,
    :italian,
    :polish
  ]

  @doc """
  Stems a word in the specified language.

  ## Arguments

  - `word` - The word to stem (string)
  - `language` - The language atom (`:english`, `:spanish`, etc.)
  - `opts` - Keyword list of options
    - `ignore_stopwords` - If `true`, returns stopwords unchanged (default: `false`)

  ## Returns

  The stemmed word as a string.

  ## Examples

      iex> ExNlp.Snowball.stem("running", :english)
      "run"

      iex> ExNlp.Snowball.stem("beautifully", :english)
      "beauti"
  """
  def stem(word, language, opts \\ []) when is_binary(word) and language in @supported_languages do
    ignore_stopwords = Keyword.get(opts, :ignore_stopwords, false)

    # Check if word is a stopword
    if ignore_stopwords and ExNlp.Stopwords.is_stopword?(word, language) do
      word
    else
      stemmer = get_stemmer(language)
      stemmer.stem(word)
    end
  end

  @doc """
  Stems multiple words.

  ## Examples

      iex> ExNlp.Snowball.stem_words(["running", "jumping"], :english)
      ["run", "jump"]
  """
  def stem_words(words, language, opts \\ []) when is_list(words) do
    Enum.map(words, &stem(&1, language, opts))
  end

  @doc """
  Returns the list of supported languages.

  ## Examples

      iex> ExNlp.Snowball.supported_languages()
      [:english, :spanish, :portuguese, :french, :german, :italian, :polish]
  """
  def supported_languages, do: @supported_languages

  @doc """
  Checks if a language is supported.

  ## Examples

      iex> ExNlp.Snowball.supported?(:english)
      true

      iex> ExNlp.Snowball.supported?(:japanese)
      false
  """
  def supported?(language), do: language in @supported_languages

  # Internal: Get the stemmer module for a language
  defp get_stemmer(:english), do: ExNlp.Snowball.English
  defp get_stemmer(:spanish), do: ExNlp.Snowball.Spanish
  defp get_stemmer(:portuguese), do: ExNlp.Snowball.Portuguese
  defp get_stemmer(:french), do: ExNlp.Snowball.French
  defp get_stemmer(:german), do: ExNlp.Snowball.German
  defp get_stemmer(:italian), do: ExNlp.Snowball.Italian
  defp get_stemmer(:polish), do: ExNlp.Snowball.Polish
end
