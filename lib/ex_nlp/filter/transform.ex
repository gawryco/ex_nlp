defmodule ExNlp.Filter.Transform do
  @moduledoc """
  Token transformation filters.

  Provides pattern replacement and deduplication utilities.
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @typedoc "Pattern for regex replacement"
  @type pattern :: Regex.t() | String.t()

  @doc """
  Removes duplicate tokens while preserving position information.

  Keeps the first occurrence of each unique token text.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "the", position: 0}, %ExNlp.Token{text: "quick", position: 1}, %ExNlp.Token{text: "the", position: 2}]
      iex> ExNlp.Filter.Transform.unique(tokens)
      [%ExNlp.Token{text: "the", position: 0}, %ExNlp.Token{text: "quick", position: 1}]
  """
  @spec unique([token()|binary()]) :: [token()|binary()]
  def unique(tokens) when is_list(tokens) do
    tokens
    |> Enum.uniq_by(
      fn token ->
        case token do
          %Token{} = token -> token.text
          _ -> token
        end
      end
      )
  end


  @doc """
  Removes tokens that match a pattern.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "word123"}, %ExNlp.Token{text: "test456"}]
      iex> ExNlp.Filter.Transform.pattern_replace(tokens, ~r/\d/, "")
      [%ExNlp.Token{text: "word"}, %ExNlp.Token{text: "test"}]
  """
  @spec pattern_replace([token()], pattern(), String.t()) :: [token()]
  def pattern_replace(tokens, pattern, replacement \\ "") when is_list(tokens) do
    Enum.map(tokens, fn %Token{} = token ->
      %{token | text: String.replace(token.text, pattern, replacement)}
    end)
  end
end
