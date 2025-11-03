defmodule ExNlp.Canonical do
  @moduledoc """
  Convert terms to canonical forms using stemming.

  This module provides functions to normalize words to their canonical
  (root) forms, primarily using the Snowball stemmer. Useful for search
  indexing where you want "running", "runs", and "ran" to all map to "run".

  ## Examples

      # Canonicalize a single word
      iex> ExNlp.Canonical.canonicalize("running", :english)
      "run"

      # Canonicalize a list of tokens
      iex> tokens = [%ExNlp.Token{text: "running"}, %ExNlp.Token{text: "jumping"}]
      iex> ExNlp.Canonical.canonicalize_tokens(tokens, :english)
      [%ExNlp.Token{text: "run"}, %ExNlp.Token{text: "jump"}]

      # Canonicalize a list of strings
      iex> ExNlp.Canonical.canonicalize_words(["running", "jumping"], :english)
      ["run", "jump"]
  """

  alias ExNlp.{Snowball, Token}

  @typedoc "A token struct"
  @type token :: Token.t()

  @typedoc "Supported language atoms"
  @type language :: atom()

  @doc """
  Converts a word to its canonical form using stemming.

  Handles errors gracefully, returning the original word if stemming fails.

  ## Examples

      iex> ExNlp.Canonical.canonicalize("running", :english)
      "run"

      iex> ExNlp.Canonical.canonicalize("unknown_word", :english)
      "unknown_word"
  """
  @spec canonicalize(String.t(), language()) :: String.t()
  def canonicalize(word, lang) when is_binary(word) do
    case Snowball.stem(word, lang) do
      stemmed when is_binary(stemmed) -> stemmed
      _ -> word
    end
  rescue
    _ -> word
  end

  @doc """
  Converts a list of words (strings) to their canonical forms.

  ## Examples

      iex> ExNlp.Canonical.canonicalize_words(["running", "jumping"], :english)
      ["run", "jump"]
  """
  @spec canonicalize_words([String.t()], language()) :: [String.t()]
  def canonicalize_words(words, lang) when is_list(words) do
    Enum.map(words, fn word -> canonicalize(word, lang) end)
  end

  @doc """
  Converts tokens to their canonical forms.

  Preserves token metadata (position, offsets) while updating the text field.

  ## Examples

      iex> tokens = [%ExNlp.Token{text: "running", position: 0}, %ExNlp.Token{text: "jumping", position: 1}]
      iex> ExNlp.Canonical.canonicalize_tokens(tokens, :english)
      [%ExNlp.Token{text: "run", position: 0}, %ExNlp.Token{text: "jump", position: 1}]
  """
  @spec canonicalize_tokens([token()], language()) :: [token()]
  def canonicalize_tokens(tokens, lang) when is_list(tokens) do
    Enum.map(tokens, fn
      %Token{} = token ->
        canonical_text = canonicalize(token.text, lang)
        %{token | text: canonical_text}

      token when is_map(token) ->
        # Support plain maps for backward compatibility
        canonical_text = canonicalize(token[:text] || Map.get(token, "text"), lang)
        Map.put(token, :text, canonical_text)
    end)
  end
end
