defmodule ExNlp.PositionTest do
  use ExUnit.Case
  doctest ExNlp.Position

  alias ExNlp.Position

  describe "word_positions/2" do
    test "finds all positions of a word" do
      tokens = ["the", "quick", "brown", "fox", "quick"]
      assert Position.word_positions(tokens, "quick") == [1, 4]
      assert Position.word_positions(tokens, "brown") == [2]
    end

    test "returns empty list for word not found" do
      tokens = ["the", "quick", "brown"]
      assert Position.word_positions(tokens, "fox") == []
    end

    test "is case-insensitive" do
      tokens = ["The", "Quick", "Brown"]
      assert Position.word_positions(tokens, "the") == [0]
      assert Position.word_positions(tokens, "QUICK") == [1]
    end

    test "handles token maps" do
      alias ExNlp.Token
      tokens = [
        %Token{text: "the", position: 0},
        %Token{text: "quick", position: 1},
        %Token{text: "the", position: 2}
      ]
      assert Position.word_positions(tokens, "the") == [0, 2]
    end
  end

  describe "position_map/1" do
    test "creates map of words to positions" do
      tokens = ["the", "quick", "brown", "the"]
      map = Position.position_map(tokens)

      assert map["the"] == [0, 3]
      assert map["quick"] == [1]
      assert map["brown"] == [2]
    end

    test "handles empty token list" do
      assert Position.position_map([]) == %{}
    end
  end

  describe "phrase_positions/2" do
    test "finds phrase positions" do
      tokens = ["the", "quick", "brown", "fox", "quick", "brown"]
      assert Position.phrase_positions(tokens, ["quick", "brown"]) == [1, 4]
    end

    test "returns empty list for phrase not found" do
      tokens = ["the", "quick", "brown"]
      assert Position.phrase_positions(tokens, ["fox", "the"]) == []
    end

    test "is case-insensitive" do
      tokens = ["The", "Quick", "Brown"]
      assert Position.phrase_positions(tokens, ["the", "quick"]) == [0]
    end
  end

  describe "proximity/4" do
    test "checks if terms are within distance" do
      tokens = ["the", "quick", "brown", "fox"]
      assert Position.proximity(tokens, "quick", "fox", 3) == true
      assert Position.proximity(tokens, "quick", "fox", 1) == false
    end

    test "returns false if terms don't appear" do
      tokens = ["the", "quick", "brown"]
      assert Position.proximity(tokens, "quick", "nonexistent", 10) == false
    end

    test "handles same term" do
      tokens = ["the", "quick", "quick", "brown"]
      # Same term at positions 1 and 2, distance 1
      assert Position.proximity(tokens, "quick", "quick", 1) == true
    end
  end
end
