defmodule ExNlp.Filter.Stopwords do
  @moduledoc """
  Stopword filtering for tokens.

  Removes stop words from token streams using ExNlp.Stopwords.
  """

  alias ExNlp.{Stopwords, Token}

  @typedoc "A token struct"
  @type token :: Token.t()

  @typedoc "Supported language atoms"
  @type language :: atom()

  @doc """
  Removes stop words from the token stream.

  Supports multiple languages. Defaults to English if language not specified.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "the"}, %ExNlp.Token{text: "quick"}, %ExNlp.Token{text: "brown"}]
      iex> ExNlp.Filter.Stopwords.filter(tokens, :english)
      [%ExNlp.Token{text: "quick"}, %ExNlp.Token{text: "brown"}]
  """
  @spec filter([token()], language()) :: [token()]
  def filter(tokens, lang \\ :english) when is_list(tokens) do
    Stopwords.remove(tokens, lang)
  end
end
