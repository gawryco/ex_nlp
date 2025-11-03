defmodule ExNlp.Filter do
  @moduledoc """
  Unified API for token filtering operations.

  This module provides convenient access to all filter submodules:
  - `ExNlp.Filter.Stopwords` - Stopword removal
  - `ExNlp.Filter.Length` - Length-based filtering
  - `ExNlp.Filter.Case` - Case conversion
  - `ExNlp.Filter.Transform` - Pattern replacement and deduplication

  ## Examples

      # Filter pipeline
      iex> tokens = [%ExNlp.Token{text: "The"}, %ExNlp.Token{text: "quick"}]
      ...> tokens
      ...> |> ExNlp.Filter.lowercase()
      ...> |> ExNlp.Filter.stop_words(:english)
      ...> |> ExNlp.Filter.min_length(3)
      [%ExNlp.Token{text: "quick"}]
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @typedoc "Supported language atoms"
  @type language :: atom()

  @typedoc "Pattern for regex replacement"
  @type pattern :: Regex.t() | String.t()

  # Delegate to submodules

  @doc """
  Removes stop words from tokens. Delegates to `ExNlp.Filter.Stopwords.filter/2`.
  """
  @spec stop_words([token()], language()) :: [token()]
  defdelegate stop_words(tokens, lang \\ :english), to: ExNlp.Filter.Stopwords, as: :filter

  @doc """
  Converts tokens to lowercase. Delegates to `ExNlp.Filter.Case.lowercase/1`.
  """
  @spec lowercase([token()]) :: [token()]
  defdelegate lowercase(tokens), to: ExNlp.Filter.Case

  @doc """
  Converts tokens to uppercase. Delegates to `ExNlp.Filter.Case.uppercase/1`.
  """
  @spec uppercase([token()]) :: [token()]
  defdelegate uppercase(tokens), to: ExNlp.Filter.Case

  @doc """
  Filters tokens by minimum length. Delegates to `ExNlp.Filter.Length.minimum/2`.
  """
  @spec min_length([token()], non_neg_integer()) :: [token()]
  defdelegate min_length(tokens, min_len \\ 2), to: ExNlp.Filter.Length, as: :minimum

  @doc """
  Filters tokens by maximum length. Delegates to `ExNlp.Filter.Length.maximum/2`.
  """
  @spec max_length([token()], non_neg_integer()) :: [token()]
  defdelegate max_length(tokens, max_len \\ 50), to: ExNlp.Filter.Length, as: :maximum

  @doc """
  Removes duplicate tokens. Delegates to `ExNlp.Filter.Transform.unique/1`.
  """
  @spec unique([token()]) :: [token()]
  defdelegate unique(tokens), to: ExNlp.Filter.Transform

  @doc """
  Replaces patterns in token text. Delegates to `ExNlp.Filter.Transform.pattern_replace/3`.
  """
  @spec pattern_replace([token()], pattern(), String.t()) :: [token()]
  defdelegate pattern_replace(tokens, pattern, replacement \\ ""), to: ExNlp.Filter.Transform
end
