defmodule ExNlp.Tokenizer.StandardTest do
  use ExUnit.Case
  doctest ExNlp.Tokenizer.Standard

  alias ExNlp.Tokenizer.Standard

  describe "tokenize/1" do
    test "tokenizes basic text" do
      tokens = Standard.tokenize("Hello world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 0).position == 0
      assert Enum.at(tokens, 1).text == "world"
      assert Enum.at(tokens, 1).position == 1
    end

    test "preserves original case" do
      tokens = Standard.tokenize("Hello WORLD")

      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "WORLD"
    end

    test "splits on punctuation" do
      tokens = Standard.tokenize("Hello, world!")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles multiple spaces" do
      tokens = Standard.tokenize("Hello    world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles empty string" do
      tokens = Standard.tokenize("")
      assert tokens == []
    end

    test "handles whitespace-only string" do
      tokens = Standard.tokenize("   ")
      assert tokens == []
    end

    test "tracks offsets correctly" do
      tokens = Standard.tokenize("Hello, world!")

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 5
      assert Enum.at(tokens, 1).start_offset == 7
      assert Enum.at(tokens, 1).end_offset == 12
    end

    test "handles unicode characters" do
      tokens = Standard.tokenize("Hello 世界")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "世界"
    end

    test "handles numbers" do
      tokens = Standard.tokenize("Hello 123 world")

      assert length(tokens) == 3
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "123"
      assert Enum.at(tokens, 2).text == "world"
    end

    test "handles special characters" do
      tokens = Standard.tokenize("Hello @#$ world")

      assert length(tokens) >= 2
      assert Enum.at(tokens, 0).text == "Hello"
      last_token = List.last(tokens)
      assert last_token.text == "world"
    end
  end

  describe "span_tokenize/1" do
    test "returns correct spans" do
      spans = Standard.span_tokenize("Hello, world!")

      assert spans == [{0, 5}, {7, 12}]
    end

    test "handles empty string" do
      spans = Standard.span_tokenize("")
      assert spans == []
    end

    test "spans match token offsets" do
      text = "Hello world"
      tokens = Standard.tokenize(text)
      spans = Standard.span_tokenize(text)

      assert length(tokens) == length(spans)

      Enum.zip(tokens, spans)
      |> Enum.each(fn {token, {start, finish}} ->
        assert token.start_offset == start
        assert token.end_offset == finish
      end)
    end
  end
end
