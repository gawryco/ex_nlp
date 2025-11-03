defmodule ExNlp.Tokenizer.WhitespaceTest do
  use ExUnit.Case
  doctest ExNlp.Tokenizer.Whitespace

  alias ExNlp.Tokenizer.Whitespace

  describe "tokenize/1" do
    test "tokenizes basic text" do
      tokens = Whitespace.tokenize("Hello world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "preserves case" do
      tokens = Whitespace.tokenize("Hello WORLD")

      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "WORLD"
    end

    test "preserves punctuation in tokens" do
      tokens = Whitespace.tokenize("Hello, world!")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello,"
      assert Enum.at(tokens, 1).text == "world!"
    end

    test "handles multiple spaces" do
      tokens = Whitespace.tokenize("Hello    world")

      assert length(tokens) == 2
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
    end

    test "handles empty string" do
      tokens = Whitespace.tokenize("")
      assert tokens == []
    end

    test "handles whitespace-only string" do
      tokens = Whitespace.tokenize("   ")
      assert tokens == []
    end

    test "tracks offsets correctly" do
      tokens = Whitespace.tokenize("Hello world")

      assert Enum.at(tokens, 0).start_offset == 0
      assert Enum.at(tokens, 0).end_offset == 5
      assert Enum.at(tokens, 1).start_offset == 6
      assert Enum.at(tokens, 1).end_offset == 11
    end

    test "handles tabs and newlines" do
      tokens = Whitespace.tokenize("Hello\tworld\nfoo")

      assert length(tokens) == 3
      assert Enum.at(tokens, 0).text == "Hello"
      assert Enum.at(tokens, 1).text == "world"
      assert Enum.at(tokens, 2).text == "foo"
    end
  end

  describe "span_tokenize/1" do
    test "returns correct spans" do
      spans = Whitespace.span_tokenize("Hello world")

      assert spans == [{0, 5}, {6, 11}]
    end

    test "spans match token offsets" do
      text = "Hello world test"
      tokens = Whitespace.tokenize(text)
      spans = Whitespace.span_tokenize(text)

      assert length(tokens) == length(spans)

      Enum.zip(tokens, spans)
      |> Enum.each(fn {token, {start, finish}} ->
        assert token.start_offset == start
        assert token.end_offset == finish
      end)
    end
  end
end
