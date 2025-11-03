defmodule ExNlp.FilterTest do
  use ExUnit.Case, async: true
  alias ExNlp.{Filter, Token}

  @test_tokens [
    %Token{text: "the", position: 0},
    %Token{text: "quick", position: 1},
    %Token{text: "brown", position: 2},
    %Token{text: "fox", position: 3},
    %Token{text: "jumped", position: 4},
    %Token{text: "over", position: 5},
    %Token{text: "the", position: 6},
    %Token{text: "lazy", position: 7},
    %Token{text: "dog", position: 8}
  ]

  setup do
    # Clear the cache before each test to ensure isolation
    ExNlp.Stopwords.clear_cache()
    on_exit(fn -> ExNlp.Stopwords.clear_cache() end)
  end

  describe "stop_words/2" do
    test "removes English stop words from tokens" do
      result = Filter.stop_words(@test_tokens, :english)

      assert Enum.map(result, & &1.text) == ["quick", "brown", "fox", "jumped", "lazy", "dog"]
      # Verify position is preserved
      assert [%Token{text: "quick", position: 1} | _] = result
    end

    test "defaults to English if no language specified" do
      result = Filter.stop_words(@test_tokens)
      assert length(result) < length(@test_tokens)
    end

    test "handles empty token list" do
      assert Filter.stop_words([], :english) == []
    end

    test "removes Spanish stop words" do
      tokens = [
        %Token{text: "el", position: 0},
        %Token{text: "perro", position: 1},
        %Token{text: "está", position: 2},
        %Token{text: "en", position: 3}
      ]

      result = Filter.stop_words(tokens, :spanish)

      # Should remove common stop words like "está", "el" and "en", keep "perro"
      assert length(result) == 1
      assert Enum.map(result, & &1.text) == ["perro"]
    end

    test "removes French stop words" do
      tokens = [
        %Token{text: "le", position: 0},
        %Token{text: "chat", position: 1},
        %Token{text: "est", position: 2}
      ]

      result = Filter.stop_words(tokens, :french)
      assert length(result) == 1
      assert Enum.at(result, 0).text == "chat"
    end
  end

  describe "min_length/2" do
    test "filters tokens by minimum length" do
      tokens = [
        %Token{text: "a", position: 0},
        %Token{text: "an", position: 1},
        %Token{text: "the", position: 2},
        %Token{text: "quick", position: 3}
      ]

      result = Filter.min_length(tokens, 2)

      assert Enum.map(result, & &1.text) == ["an", "the", "quick"]
    end

    test "defaults to minimum length of 2" do
      tokens = [%Token{text: "a", position: 0}, %Token{text: "ab", position: 1}]
      result = Filter.min_length(tokens)

      assert length(result) == 1
      assert Enum.at(result, 0).text == "ab"
    end
  end

  describe "max_length/2" do
    test "filters tokens by maximum length" do
      tokens = [
        %Token{text: "a", position: 0},
        %Token{text: "ab", position: 1},
        %Token{text: "abcde", position: 2}
      ]

      result = Filter.max_length(tokens, 4)

      assert Enum.map(result, & &1.text) == ["a", "ab"]
    end

    test "defaults to maximum length of 50" do
      tokens = [%Token{text: "short", position: 0}, %Token{text: String.duplicate("a", 100), position: 1}]
      result = Filter.max_length(tokens)

      # Only the short word should pass
      assert length(result) == 1
      assert Enum.at(result, 0).text == "short"
    end
  end

  describe "unique/1" do
    test "removes duplicate tokens" do
      tokens = [
        %Token{text: "the", position: 0},
        %Token{text: "quick", position: 1},
        %Token{text: "the", position: 2},
        %Token{text: "brown", position: 3},
        %Token{text: "the", position: 4}
      ]

      result = Filter.unique(tokens)

      assert length(result) == 3
      assert Enum.map(result, & &1.text) == ["the", "quick", "brown"]
    end

    test "preserves first occurrence position" do
      tokens = [
        %Token{text: "the", position: 5},
        %Token{text: "quick", position: 10},
        %Token{text: "the", position: 20}
      ]

      result = Filter.unique(tokens)

      assert [%Token{text: "the", position: 5}, %Token{text: "quick", position: 10}] = result
    end
  end

  describe "pattern_replace/3" do
    test "replaces patterns with default empty string" do
      tokens = [
        %Token{text: "word123", position: 0},
        %Token{text: "test456", position: 1}
      ]

      result = Filter.pattern_replace(tokens, ~r/\d/, "")

      assert Enum.map(result, & &1.text) == ["word", "test"]
    end

    test "replaces patterns with custom replacement" do
      tokens = [%Token{text: "test-file.txt", position: 0}]
      result = Filter.pattern_replace(tokens, ~r/-/, "_")

      assert Enum.map(result, & &1.text) == ["test_file.txt"]
    end

    test "replaces simple strings" do
      tokens = [%Token{text: "Hello, World!", position: 0}]
      result = Filter.pattern_replace(tokens, ",", "")

      assert Enum.map(result, & &1.text) == ["Hello World!"]
    end
  end

  describe "integration: multiple filters applied in sequence" do
    test "applies multiple filters in sequence" do
      tokens = [
        %Token{text: "The", position: 0},
        %Token{text: "QUICK", position: 1},
        %Token{text: "brown", position: 2},
        %Token{text: "fox", position: 3},
        %Token{text: "runs", position: 4}
      ]

      result =
        tokens
        |> Filter.lowercase()
        |> Filter.stop_words(:english)
        |> Filter.min_length(3)

      # After lowercase: ["the", "quick", "brown", "fox", "runs"]
      # After stop_words: ["quick", "brown", "fox", "runs"] (removes "the")
      # After min_length(3): ["quick", "brown", "fox", "runs"]
      assert Enum.map(result, & &1.text) == ["quick", "brown", "fox", "runs"]
    end
  end
end
