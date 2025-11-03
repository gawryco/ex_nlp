defmodule ExNlp.Filter.Case do
  @moduledoc """
  Case conversion filtering for tokens.

  Converts token text to uppercase or lowercase while preserving metadata.
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @doc """
  Converts all tokens to lowercase.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "The"}, %ExNlp.Token{text: "QUICK"}]
      iex> ExNlp.Filter.Case.lowercase(tokens)
      [%ExNlp.Token{text: "the"}, %ExNlp.Token{text: "quick"}]
  """
  @spec lowercase([token()|String.t()]) :: [token()|String.t()]
  def lowercase(tokens) when is_list(tokens) do
    tokens
    |> Enum.map(fn token ->
      case token do
        %Token{} = token -> %{token | text: String.downcase(token.text)}
        _ -> token
      end
    end)
  end

  @doc """
  Converts all tokens to uppercase.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "hello"}, %ExNlp.Token{text: "world"}]
      iex> ExNlp.Filter.Case.uppercase(tokens)
      [%ExNlp.Token{text: "HELLO"}, %ExNlp.Token{text: "WORLD"}]
  """
  @spec uppercase([token()]) :: [token()]
  def uppercase(tokens) when is_list(tokens) do
    tokens
    |> Enum.map(fn token ->
      case token do
        %Token{} = token -> %{token | text: String.upcase(token.text)}
        _ -> token
      end
    end)
  end
end
