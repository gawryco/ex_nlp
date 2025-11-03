defmodule ExNlp.Snowball.EnglishTest do
  use ExUnit.Case
  alias ExNlp.Snowball.English

  describe "English stemmer - verbs" do
    test "stems present participles" do
      assert English.stem("running") == "run"
      assert English.stem("jumping") == "jump"
      assert English.stem("walking") == "walk"
      assert English.stem("flying") == "fli"
    end

    test "stems past tense" do
      assert English.stem("walked") == "walk"
      assert English.stem("jumped") == "jump"
      assert English.stem("played") == "play"
      assert English.stem("tried") == "tri"
    end

    test "stems third person singular" do
      assert English.stem("runs") == "run"
      assert English.stem("flies") == "fli"
      assert English.stem("tries") == "tri"
      assert English.stem("goes") == "goe"
    end
  end

  describe "English stemmer - nouns" do
    test "stems regular plurals" do
      assert English.stem("cats") == "cat"
      assert English.stem("dogs") == "dog"
      assert English.stem("houses") == "hous"
    end

    test "stems irregular plurals" do
      assert English.stem("ponies") == "poni"
      assert English.stem("ties") == "tie"
      assert English.stem("caresses") == "caress"
    end
  end

  describe "English stemmer - adjectives" do
    test "stems comparative and superlative forms" do
      assert English.stem("bigger") == "bigger"
      assert English.stem("biggest") == "biggest"
      assert English.stem("happier") == "happier"
      assert English.stem("happiest") == "happiest"
    end

    test "stems adjectives with suffixes" do
      assert English.stem("beautiful") == "beauti"
      assert English.stem("wonderful") == "wonder"
      assert English.stem("national") == "nation"
      assert English.stem("ational") == "ation"
    end
  end

  describe "English stemmer - adverbs" do
    test "stems -ly adverbs" do
      assert English.stem("happily") == "happili"
      assert English.stem("quickly") == "quick"
      assert English.stem("slowly") == "slowli"
    end
  end

  describe "English stemmer - complex words" do
    test "stems words with multiple suffixes" do
      assert English.stem("generalization") == "general"
      assert English.stem("nationalizations") == "nation"
      assert English.stem("sensational") == "sensat"
    end
  end

  describe "English stemmer - special cases" do
    test "handles apostrophes" do
      assert English.stem("running's") == "run"
      assert English.stem("it's") == "it"
    end

    test "handles empty and short strings" do
      assert English.stem("") == ""
      assert English.stem("a") == "a"
      assert English.stem("is") == "is"
      assert English.stem("sky") == "sky"
    end

    test "handles uppercase input" do
      assert English.stem("RUNNING") == "run"
      assert English.stem("RuNnInG") == "run"
      assert English.stem("BEAUTIFUL") == "beauti"
    end
  end

  describe "English stemmer - Porter2 specific" do
    test "handles step 1a correctly" do
      assert English.stem("caresses") == "caress"
      assert English.stem("ponies") == "poni"
      assert English.stem("ties") == "tie"
      assert English.stem("caress") == "caress"
    end

    test "handles step 1b correctly" do
      assert English.stem("feed") == "feed"
      assert English.stem("agreed") == "agre"
      assert English.stem("plastered") == "plaster"
      assert English.stem("bled") == "bled"
    end
  end
end
