defmodule ExNlp.Token do
  @moduledoc """
  Token struct representing a single token in text.

  A token contains the text content along with optional position and offset
  information for tracking the token's location in the original text.

  ## Fields

  - `text` (required): The token text content
  - `position` (optional, default: 0): The token's position in the tokenized sequence
  - `start_offset` (optional, default: 0): The starting byte offset in the original text
  - `end_offset` (optional, default: 0): The ending byte offset in the original text

  ## Examples

      # Create a token with just text
      iex> %ExNlp.Token{text: "hello"}
      %ExNlp.Token{text: "hello", position: 0, start_offset: 0, end_offset: 0}

      # Create a token with all fields
      iex> %ExNlp.Token{text: "hello", position: 1, start_offset: 6, end_offset: 11}
      %ExNlp.Token{text: "hello", position: 1, start_offset: 6, end_offset: 11}

      # Pattern matching
      iex> token = %ExNlp.Token{text: "hello", position: 0}
      iex> token.text
      "hello"
  """

  defstruct [
    :text,
    position: 0,
    start_offset: 0,
    end_offset: 0
  ]

  @type t :: %__MODULE__{
    text: String.t(),
    position: non_neg_integer(),
    start_offset: non_neg_integer(),
    end_offset: non_neg_integer()
  }

  @doc """
  Creates a token from a map (for backward compatibility during migration).

  Allows creating a token from maps that may have :text and optionally
  position/offset fields.

  ## Examples

      iex> ExNlp.Token.from_map(%{text: "hello"})
      %ExNlp.Token{text: "hello", position: 0, start_offset: 0, end_offset: 0}

      iex> ExNlp.Token.from_map(%{text: "hello", position: 1})
      %ExNlp.Token{text: "hello", position: 1, start_offset: 0, end_offset: 0}
  """
  @spec from_map(map()) :: t()
  def from_map(%{text: text} = map) do
    %__MODULE__{
      text: text,
      position: Map.get(map, :position, 0),
      start_offset: Map.get(map, :start_offset, 0),
      end_offset: Map.get(map, :end_offset, 0)
    }
  end

  def from_map(map) when is_map(map) do
    raise ArgumentError, "Map must have a :text key, got: #{inspect(map)}"
  end

  @doc """
  Converts a token to a map (for backward compatibility if needed).

  ## Examples

      iex> token = %ExNlp.Token{text: "hello", position: 1}
      iex> ExNlp.Token.to_map(token)
      %{text: "hello", position: 1, start_offset: 0, end_offset: 0}
  """
  @spec to_map(t()) :: map()
  def to_map(%__MODULE__{} = token) do
    Map.from_struct(token)
  end
end
