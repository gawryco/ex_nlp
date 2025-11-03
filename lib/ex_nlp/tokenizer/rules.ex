defmodule ExNlp.Tokenizer.Rules do
  @moduledoc """
  Tokenization rules for prefixes, suffixes, and infixes.

  Similar to spaCy's punctuation.py, which defines regex patterns for
  splitting tokens at prefixes, suffixes, and infixes.

  These rules define where text should be split during tokenization:
  - Prefixes: Split at the start (e.g., "$", "(", "\"")
  - Suffixes: Split at the end (e.g., ".", "!", "?")
  - Infixes: Split in the middle (e.g., hyphens, slashes)

  Reference: https://spacy.io/usage/linguistic-features#tokenization
  """

  @moduledoc since: "0.1.0"

  # Common prefix patterns (characters that should be split at the start)
  @prefixes ~r/^[\$\(\[\{"'"`"]+/

  # Common suffix patterns (characters that should be split at the end)
  @suffixes ~r/[\.\,\?\!\)\]\}"'":;]+$/

  # Infix patterns (characters that split in the middle)
  # Matches hyphens, slashes, etc. but keeps numbers together (e.g., "3-14" stays as one token)
  @infixes ~r/(?<![\d])[\-~\/](?![\d])|\.\.\.|[""`]/

  # Prefix patterns that should NOT be split (keep together)
  @prefix_not_split ~r/^(mr|mrs|ms|dr|prof|st|sr|jr|ave|blvd|etc|e\.g|i\.e|u\.s|u\.k|a\.m|p\.m)\.$/

  # Suffix patterns that should NOT be split (keep together with preceding word)
  @suffix_not_split ~r/(mr|mrs|ms|dr|prof|st|sr|jr|ave|blvd|etc|e\.g|i\.e|u\.s|u\.k|a\.m|p\.m)\.$/

  @doc """
  Checks if text should be split at a prefix.

  Returns the prefix if found, nil otherwise.
  """
  @spec check_prefix(String.t()) :: String.t() | nil
  def check_prefix(text) when is_binary(text) do
    case Regex.run(@prefixes, text) do
      [match] -> match
      _ -> nil
    end
  end

  @doc """
  Checks if text should be split at a suffix.

  Returns the suffix if found, nil otherwise.
  """
  @spec check_suffix(String.t()) :: String.t() | nil
  def check_suffix(text) when is_binary(text) do
    case Regex.run(@suffixes, text) do
      [match] -> match
      _ -> nil
    end
  end

  @doc """
  Finds infix positions where text should be split.

  Returns list of {offset, length} tuples for matches.
  """
  @spec find_infixes(String.t()) :: [{non_neg_integer(), non_neg_integer()}]
  def find_infixes(text) when is_binary(text) do
    @infixes
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn [{offset, length}] -> {offset, length} end)
  end

  @doc """
  Checks if a prefix should NOT be split (abbreviation).
  """
  @spec is_prefix_exception(String.t()) :: boolean()
  def is_prefix_exception(text) when is_binary(text) do
    Regex.match?(@prefix_not_split, String.downcase(text))
  end

  @doc """
  Checks if a suffix should NOT be split (abbreviation).
  """
  @spec is_suffix_exception(String.t()) :: boolean()
  def is_suffix_exception(text) when is_binary(text) do
    Regex.match?(@suffix_not_split, String.downcase(text))
  end

  @doc """
  Checks if text matches a URL pattern.
  URLs should typically be kept as a single token.
  """
  @spec is_url(String.t()) :: boolean()
  def is_url(text) when is_binary(text) do
    Regex.match?(~r/^https?:\/\/|^www\./i, text)
  end

  @doc """
  Checks if text matches an email pattern.
  Emails should be kept as a single token.
  """
  @spec is_email(String.t()) :: boolean()
  def is_email(text) when is_binary(text) do
    Regex.match?(~r/^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/, text)
  end

  @doc """
  Checks if text is a number (including decimals, with commas).
  Numbers should typically be kept as a single token.
  """
  @spec is_number(String.t()) :: boolean()
  def is_number(text) when is_binary(text) do
    Regex.match?(~r/^-?\d+([.,]\d+)*%?$/, text)
  end
end
