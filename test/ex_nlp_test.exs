defmodule ExNlpTest do
  use ExUnit.Case
  doctest ExNlp

  describe "ExNlp.Snowball - General API" do
    test "stems words in different languages" do
      assert ExNlp.Snowball.stem("running", :english) == "run"
      assert ExNlp.Snowball.stem("caminando", :spanish) == "camin"
      assert ExNlp.Snowball.stem("correndo", :portuguese) == "corr"
      assert ExNlp.Snowball.stem("courant", :french) == "cour"
    end

    test "stems multiple words" do
      words = ["running", "walking", "jumping"]
      assert ExNlp.Snowball.stem_words(words, :english) == ["run", "walk", "jump"]
    end

    test "supports language checking" do
      assert ExNlp.Snowball.supported?(:english) == true
      assert ExNlp.Snowball.supported?(:spanish) == true
      assert ExNlp.Snowball.supported?(:portuguese) == true
      assert ExNlp.Snowball.supported?(:french) == true
      assert ExNlp.Snowball.supported?(:japanese) == false
    end

    test "lists supported languages" do
      langs = ExNlp.Snowball.supported_languages()
      assert :english in langs
      assert :spanish in langs
      assert :portuguese in langs
      assert :french in langs
      assert :german in langs
      assert :italian in langs
      assert :polish in langs
    end
  end

  describe "ExNlp.Stopwords" do
    test "detects English stopwords" do
      assert ExNlp.Stopwords.is_stopword?("the", :english) == true
      assert ExNlp.Stopwords.is_stopword?("and", :english) == true
      assert ExNlp.Stopwords.is_stopword?("quick", :english) == false
    end

    test "detects Spanish stopwords" do
      assert ExNlp.Stopwords.is_stopword?("el", :spanish) == true
      assert ExNlp.Stopwords.is_stopword?("la", :spanish) == true
      assert ExNlp.Stopwords.is_stopword?("rápido", :spanish) == false
    end

    test "removes stopwords from list" do
      words = ["the", "quick", "brown", "fox"]
      result = ExNlp.Stopwords.remove(words, :english)
      assert result == ["quick", "brown", "fox"]
    end
  end

  describe "Cross-language comparison" do
    test "stems similar words across Romance languages" do
      # Test cognates across Romance languages

      # "beautiful" cognates
      english_beautiful = ExNlp.Snowball.stem("beautiful", :english)
      spanish_hermoso = ExNlp.Snowball.stem("hermoso", :spanish)
      portuguese_bonito = ExNlp.Snowball.stem("bonito", :portuguese)
      french_beau = ExNlp.Snowball.stem("beau", :french)

      # All should be stemmed to their roots
      assert String.length(english_beautiful) < String.length("beautiful")
      assert String.length(spanish_hermoso) < String.length("hermoso")
      assert String.length(portuguese_bonito) < String.length("bonito")
      assert String.length(french_beau) <= String.length("beau")
    end

    test "handles plural forms consistently" do
      # English
      assert ExNlp.Snowball.stem("cats", :english) == ExNlp.Snowball.stem("cat", :english)

      # Spanish
      assert ExNlp.Snowball.stem("gatos", :spanish) == ExNlp.Snowball.stem("gato", :spanish)

      # Portuguese
      assert ExNlp.Snowball.stem("gatos", :portuguese) == ExNlp.Snowball.stem("gato", :portuguese)

      # French
      assert ExNlp.Snowball.stem("chats", :french) == ExNlp.Snowball.stem("chat", :french)
    end

    test "stems cognates to similar roots" do
      # "nation" cognates across languages
      english = ExNlp.Snowball.stem("national", :english)
      spanish = ExNlp.Snowball.stem("nacional", :spanish)
      portuguese = ExNlp.Snowball.stem("nacional", :portuguese)
      french = ExNlp.Snowball.stem("national", :french)

      # All should stem to similar roots
      assert english == "nation"
      assert spanish == "nacional"
      assert portuguese == "nacional"
      assert french == "national"
    end
  end

  describe "Performance and edge cases" do
    test "handles empty strings across all languages" do
      assert ExNlp.Snowball.stem("", :english) == ""
      assert ExNlp.Snowball.stem("", :spanish) == ""
      assert ExNlp.Snowball.stem("", :portuguese) == ""
      assert ExNlp.Snowball.stem("", :french) == ""
    end

    test "handles single character words" do
      assert ExNlp.Snowball.stem("a", :english) == "a"
      assert ExNlp.Snowball.stem("a", :spanish) == "a"
      assert ExNlp.Snowball.stem("a", :portuguese) == "a"
      assert ExNlp.Snowball.stem("a", :french) == "a"
    end

    test "handles very short words" do
      assert ExNlp.Snowball.stem("is", :english) == "is"
      assert ExNlp.Snowball.stem("es", :spanish) == "es"
      assert ExNlp.Snowball.stem("é", :portuguese) == "é"
      assert ExNlp.Snowball.stem("et", :french) == "et"
    end

    test "handles uppercase input consistently" do
      assert ExNlp.Snowball.stem("RUNNING", :english) == "run"
      assert ExNlp.Snowball.stem("CORRIENDO", :spanish) == "corr"
      assert ExNlp.Snowball.stem("CORRENDO", :portuguese) == "corr"
      assert ExNlp.Snowball.stem("COURANT", :french) == "cour"
    end

    test "handles mixed case input" do
      assert ExNlp.Snowball.stem("RuNnInG", :english) == "run"
      assert ExNlp.Snowball.stem("CoRrIeNdO", :spanish) == "corr"
      assert ExNlp.Snowball.stem("CoRrEnDo", :portuguese) == "corr"
      assert ExNlp.Snowball.stem("CoUrAnT", :french) == "cour"
    end
  end

  describe "Stopwords integration with stemming" do
    test "can ignore stopwords when stemming" do
      # When ignore_stopwords is true, stopwords should not be stemmed
      assert ExNlp.Snowball.stem("the", :english, ignore_stopwords: true) == "the"
      assert ExNlp.Snowball.stem("running", :english, ignore_stopwords: true) == "run"
    end

    test "stems stopwords by default" do
      # When ignore_stopwords is false (default), all words are stemmed
      assert ExNlp.Snowball.stem("the", :english, ignore_stopwords: false) == "the"
      assert ExNlp.Snowball.stem("running", :english, ignore_stopwords: false) == "run"
    end
  end

  describe "Batch processing" do
    test "stems large lists efficiently" do
      words = for _ <- 1..100, do: "running"
      results = ExNlp.Snowball.stem_words(words, :english)
      assert length(results) == 100
      assert Enum.all?(results, &(&1 == "run"))
    end

    test "handles mixed word lists" do
      words = ["running", "beautiful", "cats", "national"]
      results = ExNlp.Snowball.stem_words(words, :english)
      assert results == ["run", "beauti", "cat", "nation"]
    end
  end
end
