defmodule ExNlp.Stopwords do
  @moduledoc """
  Stopword detection and management for multiple languages.

  This module provides functionality to check, list, and manage stopwords
  in various languages. Stopwords are loaded from files in `priv/stopwords/`
  and cached in-memory using ETS for efficient access.

  New stopwords can be added at runtime using `add_stop_word/2`.
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @typedoc "Supported language atoms"
  @type language :: atom()

  # Map language atoms to filenames
  @language_file_map %{
    :albanian => "albanian",
    :arabic => "arabic",
    :azerbaijani => "azerbaijani",
    :basque => "basque",
    :belarusian => "belarusian",
    :bengali => "bengali",
    :catalan => "catalan",
    :chinese => "chinese",
    :danish => "danish",
    :dutch => "dutch",
    :english => "english",
    :finnish => "finnish",
    :french => "french",
    :german => "german",
    :greek => "greek",
    :hebrew => "hebrew",
    :hinglish => "hinglish",
    :hungarian => "hungarian",
    :indonesian => "indonesian",
    :italian => "italian",
    :kazakh => "kazakh",
    :nepali => "nepali",
    :norwegian => "norwegian",
    :polish => "polish",
    :portuguese => "portuguese",
    :romanian => "romanian",
    :russian => "russian",
    :slovene => "slovene",
    :spanish => "spanish",
    :swedish => "swedish",
    :tajik => "tajik",
    :tamil => "tamil",
    :turkish => "turkish",
    :vietnamese => "vietnamese"
  }

  @stopwords_dir Application.app_dir(:ex_nlp, "priv/stopwords")
  @stopwords_table_name :ex_nlp_stopwords_cache

  @doc """
  Checks if a word is a stopword in the given language.

  ## Arguments

  - `word` - The word to check (will be lowercased)
  - `language` - The language atom

  ## Returns

  `true` if the word is a stopword, `false` otherwise.

  ## Examples

      iex> ExNlp.Stopwords.is_stopword?("the", :english)
      true

      iex> ExNlp.Stopwords.is_stopword?("running", :english)
      false
  """
  @spec is_stopword?(String.t(), language()) :: boolean()
  def is_stopword?(word, language) when is_binary(word) do
    word_lower = String.downcase(word)
    stopword_set = get_stop_words(language)
    MapSet.member?(stopword_set, word_lower)
  end

  @doc """
  Gets the complete list of stopwords for a language.

  ## Examples

      iex> stopwords = ExNlp.Stopwords.list(:english)
      iex> Enum.member?(stopwords, "the")
      true
  """
  @spec list(language()) :: [String.t()]
  def list(language) do
    stopword_set = get_stop_words(language)
    MapSet.to_list(stopword_set)
  end

  @doc """
  Removes stopwords from a list of words or tokens.

  Supports both lists of strings and lists of Token structs.

  ## Examples

      # With strings
      iex> words = ["the", "quick", "brown", "fox", "the"]
      iex> ExNlp.Stopwords.remove(words, :english)
      ["quick", "brown", "fox"]

      # With tokens
      iex> tokens = [%ExNlp.Token{text: "the"}, %ExNlp.Token{text: "quick"}]
      iex> ExNlp.Stopwords.remove(tokens, :english)
      [%ExNlp.Token{text: "quick"}]
  """
  @spec remove([String.t() | token()], language()) :: [String.t() | token()]
  def remove(items, language) when is_list(items) do
    stopword_set = get_stop_words(language)

    Enum.reject(items, fn
      %Token{} = token ->
        word_lower = String.downcase(token.text)
        MapSet.member?(stopword_set, word_lower)

      item when is_map(item) ->
        # Support plain maps for backward compatibility
        word = item[:text] || Map.get(item, "text", "")
        word_lower = String.downcase(word)
        MapSet.member?(stopword_set, word_lower)

      word when is_binary(word) ->
        word_lower = String.downcase(word)
        MapSet.member?(stopword_set, word_lower)
    end)
  end

  @doc """
  Returns a MapSet of stop words for the specified language.

  Loads from cache or file if not already cached.

  ## Examples

      iex> stopwords = ExNlp.Stopwords.get_stop_words(:english)
      iex> MapSet.member?(stopwords, "the")
      true
  """
  @spec get_stop_words(language()) :: MapSet.t(String.t())
  def get_stop_words(lang) do
    ensure_table_exists()

    case :ets.lookup(@stopwords_table_name, lang) do
      [{^lang, stop_words_set}] ->
        stop_words_set

      [] ->
        stop_words_set = load_stop_words(lang)
        :ets.insert(@stopwords_table_name, {lang, stop_words_set})
        stop_words_set
    end
  end

  @doc """
  Adds a new stop word to the specified language's stop words set.

  Updates the in-memory cache (does not persist to file).

  ## Examples

      iex> ExNlp.Stopwords.add_stop_word(:english, "custom")
      :ok
      iex> ExNlp.Stopwords.get_stop_words(:english) |> MapSet.member?("custom")
      true
  """
  @spec add_stop_word(language(), String.t()) :: :ok
  def add_stop_word(lang, word) when is_atom(lang) and is_binary(word) do
    ensure_table_exists()

    # Get current stop words
    stop_words_set = get_stop_words(lang)

    # Add to cache (in-memory only, does not persist to file)
    updated_set = MapSet.put(stop_words_set, word)
    :ets.insert(@stopwords_table_name, {lang, updated_set})

    :ok
  end

  @doc """
  Returns the list of supported languages.

  ## Examples

      iex> languages = ExNlp.Stopwords.supported_languages()
      iex> :english in languages
      true
  """
  @spec supported_languages() :: [language()]
  def supported_languages do
    Map.keys(@language_file_map)
  end

  @doc """
  Clears the stop words cache, forcing reload from files.

  ## Examples

      iex> ExNlp.Stopwords.clear_cache()
      :ok
  """
  @spec clear_cache() :: :ok
  def clear_cache do
    case :ets.whereis(@stopwords_table_name) do
      :undefined -> :ok
      _tid -> :ets.delete_all_objects(@stopwords_table_name)
    end
    :ok
  end

  # Private helper to ensure table exists
  defp ensure_table_exists do
    case :ets.whereis(@stopwords_table_name) do
      :undefined ->
        :ets.new(@stopwords_table_name, [:set, :public, :named_table])

      _tid ->
        :ok
    end
  end

  # Private helper functions
  defp load_stop_words(lang) do
    # Get filename from language map, fallback to #{lang}
    filename = Map.get(@language_file_map, lang, "#{lang}")
    file_path = Path.join(@stopwords_dir, filename)

    if File.exists?(file_path) do
      case File.read(file_path) do
        {:ok, content} ->
          content
          |> String.split("\n")
          |> Enum.map(&String.trim/1)
          |> Enum.reject(&(&1 == "" or is_nil(&1)))
          |> Enum.reject(fn word -> word == "" end)
          |> MapSet.new()

        {:error, _} ->
          MapSet.new()
      end
    else
      MapSet.new()
    end
  end
end
