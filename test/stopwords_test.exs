defmodule ExNlp.StopwordsTest do
  use ExUnit.Case, async: true
  alias ExNlp.{Stopwords, Token}

  setup do
    # Clear the cache before each test to ensure isolation
    Stopwords.clear_cache()
    on_exit(fn -> Stopwords.clear_cache() end)
  end

  describe "is_stopword?/2" do
    test "checks if a word is a stopword" do
      assert Stopwords.is_stopword?("the", :english) == true
      assert Stopwords.is_stopword?("running", :english) == false
    end

    test "is case insensitive" do
      assert Stopwords.is_stopword?("THE", :english) == true
      assert Stopwords.is_stopword?("The", :english) == true
    end
  end

  describe "list/1" do
    test "returns list of stopwords" do
      stopwords = Stopwords.list(:english)
      assert is_list(stopwords)
      assert "the" in stopwords
      assert "is" in stopwords
    end
  end

  describe "remove/2" do
    test "removes stopwords from list of strings" do
      words = ["the", "quick", "brown", "fox", "the"]
      result = Stopwords.remove(words, :english)
      assert result == ["quick", "brown", "fox"]
    end

    test "removes stopwords from list of tokens" do
      tokens = [
        %Token{text: "the", position: 0},
        %Token{text: "quick", position: 1},
        %Token{text: "brown", position: 2}
      ]
      result = Stopwords.remove(tokens, :english)
      assert length(result) == 2
      assert Enum.at(result, 0).text == "quick"
      assert Enum.at(result, 1).text == "brown"
    end

    test "handles empty list" do
      assert Stopwords.remove([], :english) == []
    end
  end

  describe "get_stop_words/1" do
    test "returns MapSet of stop words for English" do
      stop_words = Stopwords.get_stop_words(:english)

      assert MapSet.member?(stop_words, "the")
      assert MapSet.member?(stop_words, "is")
      assert MapSet.member?(stop_words, "a")
      assert MapSet.member?(stop_words, "over")
    end

    test "returns empty MapSet for unsupported language" do
      stop_words = Stopwords.get_stop_words(:nonexistent)
      assert stop_words == MapSet.new()
    end

    test "caches stop words after first load" do
      # First call loads from file
      stop_words1 = Stopwords.get_stop_words(:english)

      # Second call should return cached version
      stop_words2 = Stopwords.get_stop_words(:english)
      assert stop_words1 == stop_words2

      # Clear cache and verify it reloads
      Stopwords.clear_cache()
      stop_words3 = Stopwords.get_stop_words(:english)
      assert stop_words1 == stop_words3
    end
  end

  describe "add_stop_word/2" do
    test "adds new stop word to cache" do
      # Verify word is not initially a stop word
      stop_words_before = Stopwords.get_stop_words(:english)
      refute MapSet.member?(stop_words_before, "customword")

      # Add the word
      assert :ok = Stopwords.add_stop_word(:english, "customword")

      # Verify it's now in the set
      stop_words_after = Stopwords.get_stop_words(:english)
      assert MapSet.member?(stop_words_after, "customword")
    end

    test "handles adding duplicate stop word gracefully" do
      assert :ok = Stopwords.add_stop_word(:english, "duplicatetest")
      assert :ok = Stopwords.add_stop_word(:english, "duplicatetest")

      stop_words = Stopwords.get_stop_words(:english)
      assert MapSet.member?(stop_words, "duplicatetest")
    end
  end

  describe "supported_languages/0" do
    test "returns list of supported languages" do
      languages = Stopwords.supported_languages()
      assert is_list(languages)
      assert :english in languages
      assert :spanish in languages
      assert :french in languages
    end
  end

  describe "clear_cache/0" do
    test "clears the stop words cache" do
      # Load some stop words
      _ = Stopwords.get_stop_words(:english)

      # Clear the cache
      assert :ok = Stopwords.clear_cache()

      # Cache should be empty (will reload on next access)
      assert :ok = Stopwords.clear_cache()
    end
  end
end
