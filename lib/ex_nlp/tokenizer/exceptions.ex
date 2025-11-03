defmodule ExNlp.Tokenizer.Exceptions do
  @moduledoc """
  Tokenizer exceptions - special case handling for contractions, abbreviations, etc.

  Similar to spaCy's tokenizer_exceptions.py, which contains hard-coded rules
  for words that should be tokenized in a specific way.

  Examples: "can't" -> ["can", "'t"], "U.K." -> ["U.K."], "don't" -> ["do", "n't"]

  Reference: https://spacy.io/usage/linguistic-features#tokenization
  """

  @moduledoc since: "0.1.0"

  @exceptions_table_name :ex_nlp_tokenizer_exceptions

  # English contractions and special cases
  # Format: lowercase_key => list of token parts
  @english_exceptions %{
    # Contractions
    "can't" => ["can", "'t"],
    "won't" => ["will", "n't"],
    "don't" => ["do", "n't"],
    "doesn't" => ["does", "n't"],
    "didn't" => ["did", "n't"],
    "isn't" => ["is", "n't"],
    "aren't" => ["are", "n't"],
    "wasn't" => ["was", "n't"],
    "weren't" => ["were", "n't"],
    "haven't" => ["have", "n't"],
    "hasn't" => ["has", "n't"],
    "hadn't" => ["had", "n't"],
    "wouldn't" => ["would", "n't"],
    "couldn't" => ["could", "n't"],
    "shouldn't" => ["should", "n't"],
    "mustn't" => ["must", "n't"],
    "mightn't" => ["might", "n't"],
    "shan't" => ["shall", "n't"],
    "mayn't" => ["may", "n't"],
    "needn't" => ["need", "n't"],
    "oughtn't" => ["ought", "n't"],
    "daren't" => ["dare", "n't"],
    "usedn't" => ["used", "n't"],

    # Possessives and contractions with 's, 're, 've, 'll, 'd
    "'s" => ["'s"],
    "'re" => ["'re"],
    "'ve" => ["'ve"],
    "'ll" => ["'ll"],
    "'d" => ["'d"],
    "'m" => ["'m"],

    # Abbreviations that should stay together
    "u.k." => ["u.k."],
    "u.s." => ["u.s."],
    "u.s.a." => ["u.s.a."],
    "e.u." => ["e.u."],
    "etc." => ["etc."],
    "vs." => ["vs."],
    "mr." => ["mr."],
    "mrs." => ["mrs."],
    "ms." => ["ms."],
    "dr." => ["dr."],
    "prof." => ["prof."],
    "sr." => ["sr."],
    "jr." => ["jr."],
    "st." => ["st."],
    "ave." => ["ave."],
    "blvd." => ["blvd."],
    "a.m." => ["a.m."],
    "p.m." => ["p.m."],

    # Numbers with periods
    "3.14" => ["3.14"],
    "e.g." => ["e.g."],
    "i.e." => ["i.e."]
  }

  @doc """
  Checks if a word is a tokenizer exception.

  Returns the list of token parts if it's an exception, nil otherwise.
  Checks ETS table first (for runtime-added exceptions), then falls back to
  static exceptions map.
  """
  @spec lookup(String.t(), atom()) :: [String.t()] | nil
  def lookup(word, language \\ :english) when is_binary(word) do
    ensure_table_exists()
    key = String.downcase(word)

    # Check ETS table first (runtime-added exceptions)
    case :ets.lookup(@exceptions_table_name, {language, key}) do
      [{_, parts}] ->
        parts

      [] ->
        # Fall back to static exceptions
        case language do
          :english -> Map.get(@english_exceptions, key)
          _ -> nil
        end
    end
  end

  @doc """
  Returns all exceptions for a language.

  Includes both static exceptions and runtime-added exceptions from ETS.
  """
  @spec all(atom()) :: map()
  def all(language \\ :english) do
    ensure_table_exists()

    # Start with static exceptions
    static_exceptions =
      case language do
        :english -> @english_exceptions
        _ -> %{}
      end

    # Add runtime exceptions from ETS
    pattern = {{language, :"$1"}, :"$2"}
    runtime_exceptions =
      @exceptions_table_name
      |> :ets.match(pattern)
      |> Enum.reduce(%{}, fn [key, parts], acc ->
        Map.put(acc, key, parts)
      end)

    # Merge static and runtime exceptions (runtime takes precedence)
    Map.merge(static_exceptions, runtime_exceptions)
  end

  @doc """
  Adds a custom exception for a language.

  Stores the exception in an ETS table. Runtime-added exceptions take precedence
  over static exceptions. The exception is stored in-memory and persists for the
  lifetime of the application (until removed or the application stops).

  ## Examples

      iex> ExNlp.Tokenizer.Exceptions.add("gonna", ["gon", "na"], :english)
      :ok
      iex> ExNlp.Tokenizer.Exceptions.lookup("gonna", :english)
      ["gon", "na"]
      iex> ExNlp.Tokenizer.Exceptions.add("ain't", ["ai", "n't"], :english)
      :ok

  """
  @spec add(String.t(), [String.t()], atom()) :: :ok
  def add(word, parts, language \\ :english)
      when is_binary(word) and is_list(parts) and is_atom(language) do
    ensure_table_exists()
    key = {language, String.downcase(word)}

    # Store in ETS table
    :ets.insert(@exceptions_table_name, {key, parts})

    :ok
  end

  @doc """
  Removes a custom exception for a language.

  Only removes runtime-added exceptions from ETS, not static exceptions.

  ## Examples

      iex> ExNlp.Tokenizer.Exceptions.add("gonna", ["gon", "na"], :english)
      :ok
      iex> ExNlp.Tokenizer.Exceptions.remove("gonna", :english)
      :ok
      iex> ExNlp.Tokenizer.Exceptions.lookup("gonna", :english)
      nil
  """
  @spec remove(String.t(), atom()) :: :ok
  def remove(word, language \\ :english) when is_binary(word) and is_atom(language) do
    ensure_table_exists()
    key = {language, String.downcase(word)}
    :ets.delete(@exceptions_table_name, key)
    :ok
  end

  @doc """
  Clears all runtime-added exceptions for a language.

  Static exceptions remain unchanged.

  ## Examples

      iex> ExNlp.Tokenizer.Exceptions.clear(:english)
      :ok
  """
  @spec clear(atom()) :: :ok
  def clear(language \\ :english) when is_atom(language) do
    ensure_table_exists()

    # Delete all entries for this language
    pattern = {{language, :"$1"}, :_}
    matches = :ets.match(@exceptions_table_name, pattern)

    Enum.each(matches, fn [key] ->
      :ets.delete(@exceptions_table_name, {language, key})
    end)

    :ok
  end

  @doc """
  Clears all runtime-added exceptions for all languages.

  Static exceptions remain unchanged.
  """
  @spec clear_all() :: :ok
  def clear_all do
    case :ets.whereis(@exceptions_table_name) do
      :undefined -> :ok
      _tid -> :ets.delete_all_objects(@exceptions_table_name)
    end
    :ok
  end

  # Private helper to ensure table exists
  defp ensure_table_exists do
    case :ets.whereis(@exceptions_table_name) do
      :undefined ->
        :ets.new(@exceptions_table_name, [:set, :public, :named_table])

      _tid ->
        :ok
    end
  end
end
