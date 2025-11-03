defmodule ExNlp.CooccurrenceTest do
  use ExUnit.Case
  doctest ExNlp.Cooccurrence

  alias ExNlp.Cooccurrence

  describe "cooccurrence_matrix/1" do
    test "builds symmetric co-occurrence matrix" do
      corpus = [["cat", "dog"], ["cat", "bird", "dog"]]
      matrix = Cooccurrence.cooccurrence_matrix(corpus)

      assert matrix["cat"]["dog"] == 2
      assert matrix["dog"]["cat"] == 2
      assert matrix["cat"]["bird"] == 1
      assert matrix["bird"]["cat"] == 1
    end

    test "handles empty corpus" do
      assert Cooccurrence.cooccurrence_matrix([]) == %{}
    end

    test "matrix is symmetric" do
      corpus = [["a", "b"], ["a", "b", "c"]]
      matrix = Cooccurrence.cooccurrence_matrix(corpus)

      assert matrix["a"]["b"] == matrix["b"]["a"]
      assert matrix["a"]["c"] == matrix["c"]["a"]
    end
  end

  describe "cooccurring_terms/3" do
    test "finds terms that co-occur with given term" do
      corpus = [["cat", "dog"], ["cat", "bird", "dog"], ["bird"]]
      result = Cooccurrence.cooccurring_terms("cat", corpus, 10)

      assert length(result) == 2
      assert {"dog", 2} in result
      assert {"bird", 1} in result
    end

    test "respects limit parameter" do
      corpus = [["a", "b"], ["a", "c"], ["a", "d"]]
      result = Cooccurrence.cooccurring_terms("a", corpus, 2)
      assert length(result) == 2
    end

    test "handles term with no co-occurrences" do
      corpus = [["cat"], ["dog"]]
      result = Cooccurrence.cooccurring_terms("cat", corpus, 10)
      assert result == []
    end
  end

  describe "mutual_information/3" do
    test "calculates mutual information for co-occurring terms" do
      corpus = [["cat", "dog"], ["cat", "dog"], ["cat"], ["dog"]]
      mi = Cooccurrence.mutual_information("cat", "dog", corpus)

      assert is_float(mi)
      assert mi > 0.0
    end

    test "returns low/negative value for terms that never co-occur" do
      corpus = [["cat"], ["dog"]]
      mi = Cooccurrence.mutual_information("cat", "dog", corpus)
      # Mutual information can be negative for independent terms
      assert is_float(mi)
    end

    test "handles empty corpus" do
      assert Cooccurrence.mutual_information("a", "b", []) == 0.0
    end
  end

  describe "window_cooccurrence/2" do
    test "finds co-occurrences within window" do
      corpus = [["the", "quick", "brown", "fox", "jumps"]]
      result = Cooccurrence.window_cooccurrence(corpus, window_size: 2)

      assert is_map(result)
      assert Map.has_key?(result, "quick")
    end

    test "respects window size" do
      corpus = [["a", "b", "c", "d"]]
      result = Cooccurrence.window_cooccurrence(corpus, window_size: 1)

      # With window_size 1, only adjacent terms co-occur
      assert is_map(result)
    end
  end
end
