defmodule ExNlp.Normalize do
  @moduledoc """
  Text normalization and cleaning utilities.

  This module provides functions for normalizing text to standard forms,
  useful for search indexing and text analysis.

  ## Examples

      # Normalize a string
      iex> ExNlp.Normalize.lowercase("Hello World")
      "hello world"

      # Normalize tokens
      iex> tokens = [%ExNlp.Token{text: "Hello"}, %ExNlp.Token{text: "World"}]
      iex> ExNlp.Normalize.lowercase(tokens)
      [%ExNlp.Token{text: "hello"}, %ExNlp.Token{text: "world"}]
  """

  alias ExNlp.Token

  @typedoc "A token struct"
  @type token :: Token.t()

  @doc """
  Converts text or tokens to lowercase.

  ## Examples

      iex> ExNlp.Normalize.lowercase("Hello World")
      "hello world"

      iex> ExNlp.Normalize.lowercase([%ExNlp.Token{text: "Hello"}, %ExNlp.Token{text: "World"}])
      [%ExNlp.Token{text: "hello"}, %ExNlp.Token{text: "world"}]
  """
  @spec lowercase(String.t() | [token()|String.t()]) :: String.t() | [token()|String.t()]
  def lowercase(text) when is_binary(text) do
    String.downcase(text)
  end

  def lowercase(tokens) when is_list(tokens) do
    tokens
    |> Enum.map(fn token ->
      case token do
        %Token{} = token -> %{token | text: lowercase(token.text)}
        _ -> lowercase(token)
      end
    end)
  end

  @doc """
  Converts text or tokens to uppercase.

  ## Examples

      iex> ExNlp.Normalize.uppercase("hello world")
      "HELLO WORLD"

      iex> ExNlp.Normalize.uppercase([%{text: "hello"}, %{text: "world"}])
      [%{text: "HELLO"}, %{text: "WORLD"}]
  """
  @spec uppercase(String.t() | [token()|String.t()]) :: String.t() | [token()|String.t()]
  def uppercase(text) when is_binary(text) do
    String.upcase(text)
  end

  def uppercase(tokens) when is_list(tokens) do
    tokens
    |> Enum.map(fn token ->
      case token do
        %Token{} = token -> %{token | text: uppercase(token.text)}
        _ -> uppercase(token)
      end
    end)
  end

  @doc """
  Strips leading and trailing whitespace from text or tokens.

  ## Examples

      iex> ExNlp.Normalize.strip_whitespace("  hello world  ")
      "hello world"

      iex> ExNlp.Normalize.strip_whitespace([%{text: "  hello  "}, %{text: "world"}])
      [%{text: "hello"}, %{text: "world"}]
  """
  @spec strip_whitespace(String.t() | [token()]) :: String.t() | [token()]
  def strip_whitespace(text) when is_binary(text) do
    String.trim(text)
  end

  def strip_whitespace(tokens) when is_list(tokens) do
    Enum.map(tokens, fn %Token{} = token ->
      %{token | text: String.trim(token.text)}
    end)
  end

  @doc """
  Removes punctuation from text or tokens.

  ## Examples

      iex> ExNlp.Normalize.remove_punctuation("Hello, world!")
      "Hello world"

      iex> ExNlp.Normalize.remove_punctuation([%{text: "Hello,"}, %{text: "world!"}])
      [%{text: "Hello"}, %{text: "world"}]
  """
  @spec remove_punctuation(String.t() | [token()]) :: String.t() | [token()]
  def remove_punctuation(text) when is_binary(text) do
    String.replace(text, ~r/[[:punct:]]/, "")
  end

  def remove_punctuation(tokens) when is_list(tokens) do
    Enum.map(tokens, fn %Token{} = token ->
      %{token | text: String.replace(token.text, ~r/[[:punct:]]/, "")}
    end)
  end

  @doc """
  Applies Unicode normalization to text or tokens.

  Supports normalization forms: `:nfd`, `:nfc`, `:nfkd`, `:nfkc`.

  ## Examples

      iex> ExNlp.Normalize.unicode_normalize("café", :nfd)
      "cafe\u0301"

      iex> ExNlp.Normalize.unicode_normalize([%{text: "café"}], :nfc)
      [%{text: "café"}]
  """
  @spec unicode_normalize(String.t() | [token()], :nfd | :nfc | :nfkd | :nfkc) ::
          String.t() | [token()]
  def unicode_normalize(text, form) when is_binary(text) do
    String.normalize(text, form)
  end

  def unicode_normalize(tokens, form) when is_list(tokens) do
    Enum.map(tokens, fn %Token{} = token ->
      %{token | text: String.normalize(token.text, form)}
    end)
  end

  @doc """
  Applies ASCII folding to convert Unicode characters to ASCII equivalents.

  Useful for normalizing accented characters and special symbols.

  ## Examples

      iex> ExNlp.Normalize.ascii_folding("café")
      "cafe"

      iex> ExNlp.Normalize.ascii_folding([%{text: "résumé"}])
      [%{text: "resume"}]
  """
  @spec ascii_folding(String.t() | [token()]) :: String.t() | [token()]
  def ascii_folding(text) when is_binary(text) do
    text
    |> String.normalize(:nfd)
    |> String.replace(~r/[^\x00-\x7F]/, "")
  end

  def ascii_folding(tokens) when is_list(tokens) do
    Enum.map(tokens, fn %Token{} = token ->
      folded =
        token.text
        |> String.normalize(:nfd)
        |> String.replace(~r/[^\x00-\x7F]/, "")

      %{token | text: folded}
    end)
  end
end
