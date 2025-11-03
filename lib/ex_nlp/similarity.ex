defmodule ExNlp.Similarity do
  @moduledoc """
  String and word set similarity metrics.

  This module provides various algorithms for measuring similarity between
  strings and sets of words, useful for fuzzy matching and search.

  ## Examples

      # Levenshtein distance between strings
      iex> ExNlp.Similarity.levenshtein("kitten", "sitting")
      3

      # Jaccard similarity between word sets
      iex> ExNlp.Similarity.jaccard(["cat", "dog"], ["cat", "bird"])
      0.3333333333333333
  """

  @doc """
  Calculates the Levenshtein (edit) distance between two strings using matrix-based DP.

  This is the default implementation using a full matrix. For better performance
  with large strings, consider `levenshtein_tabulated/2` or `levenshtein_compact/2`.

  Returns the minimum number of single-character edits (insertions, deletions,
  or substitutions) required to change one string into another.

  ## Examples

      iex> ExNlp.Similarity.levenshtein("kitten", "sitting")
      3

      iex> ExNlp.Similarity.levenshtein("", "abc")
      3

      iex> ExNlp.Similarity.levenshtein("abc", "abc")
      0
  """

  @spec levenshtein(String.t(), String.t(), :compact) :: non_neg_integer()
  def levenshtein(s1, s2, :compact) when is_binary(s1) and is_binary(s2) do
    levenshtein_compact(s1, s2)
  end


  @spec levenshtein(String.t(), String.t(), :matrix) :: non_neg_integer()
  def levenshtein(s1, s2, :matrix) when is_binary(s1) and is_binary(s2) do
    levenshtein_matrix(s1, s2)
  end


  @spec levenshtein(String.t(), String.t(), :tabulated) :: non_neg_integer()
  def levenshtein(s1, s2, :tabulated) when is_binary(s1) and is_binary(s2) do
    levenshtein_tabulated(s1, s2)
  end

  @spec levenshtein(String.t(), String.t()) :: non_neg_integer()
  def levenshtein(s1, s2) when is_binary(s1) and is_binary(s2) do
    levenshtein_compact(s1, s2)
  end

  @doc """
  Calculates Levenshtein similarity between two strings.

  Levenshtein similarity is a normalized measure derived from Levenshtein distance.
  Returns a value between 0.0 (completely different) and 1.0 (identical strings).

  The similarity is calculated as: `1 - (distance / max(len1, len2))`

  ## Examples

      iex> ExNlp.Similarity.levenshtein_similarity("kitten", "sitting")
      0.5714285714285714

      iex> ExNlp.Similarity.levenshtein_similarity("abc", "abc")
      1.0

      iex> ExNlp.Similarity.levenshtein_similarity("abc", "xyz")
      0.0

      iex> ExNlp.Similarity.levenshtein_similarity("", "abc")
      0.0
  """
  @spec levenshtein_similarity(String.t(), String.t()) :: float()
  def levenshtein_similarity(s1, s2) when is_binary(s1) and is_binary(s2) do
    if s1 == s2 do
      1.0
    else
      len1 = String.length(s1)
      len2 = String.length(s2)

      if len1 == 0 and len2 == 0 do
        1.0
      else
        max_len = max(len1, len2)

        if max_len == 0 do
          1.0
        else
          distance = levenshtein(s1, s2)
          1.0 - (distance / max_len)
        end
      end
    end
  end


  @doc """
  Calculates Levenshtein distance using a tabulated (array-based) approach.

  This implementation uses Erlang's `:array` module for efficient memory usage.
  Generally faster than the matrix-based approach for longer strings.

  ## Examples

      iex> ExNlp.Similarity.levenshtein_tabulated("kitten", "sitting")
      3

      iex> ExNlp.Similarity.levenshtein_tabulated("house", "horses")
      2
  """
  @spec levenshtein_tabulated(String.t(), String.t()) :: non_neg_integer()
  def levenshtein_tabulated(s1, s2) when is_binary(s1) and is_binary(s2) do
    len1 = String.length(s1)
    len2 = String.length(s2)

    # Initialize array table
    table = initialize_table(len1, len2)

    # Fill the table
    table =
      Enum.reduce(1..len1, table, fn i, acc ->
        Enum.reduce(1..len2, acc, fn j, acc_inner ->
          cost = if String.at(s1, i - 1) == String.at(s2, j - 1), do: 0, else: 1

          min_cost =
            Enum.min([
              get_table_value(acc_inner, i - 1, j) + 1,
              get_table_value(acc_inner, i, j - 1) + 1,
              get_table_value(acc_inner, i - 1, j - 1) + cost
            ])

          set_table_value(acc_inner, i, j, min_cost)
        end)
      end)

    get_table_value(table, len1, len2)
  end

  @doc """
  Calculates Levenshtein distance using a compact (space-optimized) approach.

  Uses only two rows of the matrix instead of the full matrix, reducing
  memory usage from O(n*m) to O(min(n,m)).

  ## Examples

      iex> ExNlp.Similarity.levenshtein_compact("kitten", "sitting")
      3

      iex> ExNlp.Similarity.levenshtein_compact("abc", "xyz")
      3
  """
  @spec levenshtein_compact(String.t(), String.t()) :: non_neg_integer()
  def levenshtein_compact(s1, s2) when is_binary(s1) and is_binary(s2) do
    g1 = String.graphemes(s1)
    g2 = String.graphemes(s2)
    len1 = length(g1)
    len2 = length(g2)

    # Ensure s1 is the shorter string
    {shorter, longer, short_len} =
      if len1 <= len2 do
        {g1, g2, len1}
      else
        {g2, g1, len2}
      end

    # Initialize previous row (distance from empty string to each prefix)
    prev_row = Enum.to_list(0..short_len)

    # Process each character in the longer string
    Enum.reduce(longer, prev_row, fn char, prev ->
      # Initialize current row
      curr_row = [0]

      # Fill current row
      {curr_row, _} =
        Enum.reduce(shorter, {curr_row, 1}, fn s_char, {acc, j} ->
          cost = if char == s_char, do: 0, else: 1

          min_val =
            Enum.min([
              Enum.at(prev, j) + 1,      # deletion
              List.last(acc) + 1,        # insertion
              Enum.at(prev, j - 1) + cost # substitution
            ])

          {acc ++ [min_val], j + 1}
        end)

      curr_row
    end)
    |> List.last()
  end

  defp initialize_table(len1, len2) do
    # Create table with initialized values
    Enum.reduce(0..len1, %{}, fn i, acc ->
      row =
        Enum.reduce(0..len2, %{}, fn j, row_acc ->
          value = if i == 0, do: j, else: (if j == 0, do: i, else: 0)
          Map.put(row_acc, j, value)
        end)

      Map.put(acc, i, row)
    end)
  end

  defp get_table_value(table, i, j) do
    table
    |> Map.get(i, %{})
    |> Map.get(j, 0)
  end

  defp set_table_value(table, i, j, value) do
    row = Map.get(table, i, %{})
    updated_row = Map.put(row, j, value)
    Map.put(table, i, updated_row)
  end

  defp levenshtein_matrix(s1, s2) do
    g1 = String.graphemes(s1)
    g2 = String.graphemes(s2)
    n = length(g1)
    m = length(g2)

    # Build matrix
    matrix = List.duplicate(List.duplicate(0, m + 1), n + 1)

    matrix =
      Enum.reduce(1..n, matrix, fn i, acc ->
        List.update_at(acc, i, fn row -> List.update_at(row, 0, fn _ -> i end) end)
      end)

    matrix =
      Enum.reduce(1..m, matrix, fn j, acc ->
        List.update_at(acc, 0, fn row -> List.update_at(row, j, fn _ -> j end) end)
      end)

    # Fill matrix
    Enum.reduce(1..n, matrix, fn i, acc ->
      Enum.reduce(1..m, acc, fn j, acc2 ->
        cost = if Enum.at(g1, i - 1) == Enum.at(g2, j - 1), do: 0, else: 1

        min_val =
          [
            get_matrix_lev(acc2, i - 1, j) + 1,
            get_matrix_lev(acc2, i, j - 1) + 1,
            get_matrix_lev(acc2, i - 1, j - 1) + cost
          ]
          |> Enum.min()

        update_matrix_lev(acc2, i, j, min_val)
      end)
    end)
    |> get_matrix_lev(n, m)
  end

  defp get_matrix_lev(matrix, i, j) do
    matrix
    |> Enum.at(i, [])
    |> Enum.at(j, 0)
  end

  defp update_matrix_lev(matrix, i, j, value) do
    matrix
    |> List.update_at(i, fn row -> List.update_at(row, j, fn _ -> value end) end)
  end

  defp get_matrix_lcs(matrix, i, j) do
    matrix
    |> Enum.at(i, [])
    |> Enum.at(j, 0)
  end

  defp update_matrix_lcs(matrix, i, j, value) do
    matrix
    |> List.update_at(i, fn row -> List.update_at(row, j, fn _ -> value end) end)
  end

  @doc """
  Calculates the Hamming distance between two strings.

  The Hamming distance is the number of positions at which the corresponding
  characters are different. Both strings must be of equal length.

  ## Examples

      iex> ExNlp.Similarity.hamming("karolin", "kathrin")
      3

      iex> ExNlp.Similarity.hamming("hello", "hello")
      0
  """
  @spec hamming(String.t(), String.t()) :: non_neg_integer()
  def hamming(s1, s2) when is_binary(s1) and is_binary(s2) do
    if byte_size(s1) != byte_size(s2) do
      raise ArgumentError, "Strings must be of equal length for Hamming distance"
    end

    String.graphemes(s1)
    |> Enum.zip(String.graphemes(s2))
    |> Enum.count(fn {c1, c2} -> c1 != c2 end)
  end

  @doc """
  Calculates the Jaccard similarity coefficient between two sets of words.

  Jaccard similarity is the size of the intersection divided by the size of
  the union of the two sets.

  Returns a value between 0.0 and 1.0, where 1.0 means identical sets.

  ## Examples

      iex> ExNlp.Similarity.jaccard(["cat", "dog"], ["cat", "bird"])
      0.3333333333333333

      iex> ExNlp.Similarity.jaccard(["cat", "dog"], ["cat", "dog"])
      1.0

      iex> ExNlp.Similarity.jaccard(["cat"], ["dog"])
      0.0
  """
  @spec jaccard([String.t()], [String.t()]) :: float()
  def jaccard(set1, set2) when is_list(set1) and is_list(set2) do
    set1_mapset = MapSet.new(set1)
    set2_mapset = MapSet.new(set2)

    intersection_size = MapSet.intersection(set1_mapset, set2_mapset) |> MapSet.size()
    union_size = MapSet.union(set1_mapset, set2_mapset) |> MapSet.size()

    if union_size == 0 do
      0.0
    else
      intersection_size / union_size
    end
  end

  @doc """
  Calculates the Dice coefficient (Sørensen-Dice coefficient) between two sets of words.

  Similar to Jaccard, but gives more weight to common elements.

  Returns a value between 0.0 and 1.0.

  ## Examples

      iex> ExNlp.Similarity.dice_coefficient(["cat", "dog"], ["cat", "bird"])
      0.5

      iex> ExNlp.Similarity.dice_coefficient(["cat", "dog"], ["cat", "dog"])
      1.0
  """
  @spec dice_coefficient([String.t()], [String.t()]) :: float()
  def dice_coefficient(set1, set2) when is_list(set1) and is_list(set2) do
    set1_mapset = MapSet.new(set1)
    set2_mapset = MapSet.new(set2)

    intersection_size = MapSet.intersection(set1_mapset, set2_mapset) |> MapSet.size()
    total_size = MapSet.size(set1_mapset) + MapSet.size(set2_mapset)

    if total_size == 0 do
      0.0
    else
      2.0 * intersection_size / total_size
    end
  end

  @doc """
  Finds the length of the longest common subsequence (LCS) between two strings.

  A subsequence is a sequence that can be derived from another sequence by
  deleting some elements without changing the order.

  ## Examples

      iex> ExNlp.Similarity.longest_common_subsequence("ABCDGH", "AEDFHR")
      3

      iex> ExNlp.Similarity.longest_common_subsequence("AGGTAB", "GXTXAYB")
      4
  """
  @spec longest_common_subsequence(String.t(), String.t()) :: non_neg_integer()
  def longest_common_subsequence(s1, s2) when is_binary(s1) and is_binary(s2) do
    g1 = String.graphemes(s1)
    g2 = String.graphemes(s2)
    n = length(g1)
    m = length(g2)

    # Build DP table
    matrix = List.duplicate(List.duplicate(0, m + 1), n + 1)

    Enum.reduce(1..n, matrix, fn i, acc ->
      Enum.reduce(1..m, acc, fn j, acc2 ->
        if Enum.at(g1, i - 1) == Enum.at(g2, j - 1) do
          # Characters match
          lcs = get_matrix_lcs(acc2, i - 1, j - 1) + 1
          update_matrix_lcs(acc2, i, j, lcs)
        else
          # Take maximum of left or top
          lcs = max(get_matrix_lcs(acc2, i - 1, j), get_matrix_lcs(acc2, i, j - 1))
          update_matrix_lcs(acc2, i, j, lcs)
        end
      end)
    end)
    |> get_matrix_lcs(n, m)
  end

  @doc """
  Calculates the Jaro similarity between two strings.

  Jaro similarity is a string metric measuring similarity between two strings.
  Returns a value between 0.0 (no similarity) and 1.0 (identical strings).

  ## Examples

      iex> ExNlp.Similarity.jaro_similarity("martha", "marhta")
      0.9444444444444445

      iex> ExNlp.Similarity.jaro_similarity("dwayne", "duane")
      0.8222222222222223

      iex> ExNlp.Similarity.jaro_similarity("abc", "xyz")
      0.0
  """
  @spec jaro_similarity(String.t(), String.t()) :: float()
  def jaro_similarity(s1, s2) when is_binary(s1) and is_binary(s2) do
    if s1 == s2 do
      1.0
    else
      len1 = String.length(s1)
      len2 = String.length(s2)

      if len1 == 0 or len2 == 0 do
        0.0
      else
        match_window = max(len1, len2) |> div(2) |> max(0)
        {matches, transpositions} = find_matches(s1, s2, match_window)

        if matches == 0 do
          0.0
        else
          trans_count = count_transpositions(s1, s2, match_window, transpositions)

          m = matches
          t = trans_count

          # Jaro formula: (m/|s1| + m/|s2| + (m-t)/m) / 3
          (m / len1 + m / len2 + (m - t) / m) / 3.0
        end
      end
    end
  end

  @doc """
  Calculates the Jaro-Winkler similarity between two strings.

  Jaro-Winkler is an extension of Jaro that gives more favorable ratings to
  strings that match from the beginning up to a maximum prefix length.

  ## Options

  - `:prefix_length` - Maximum prefix length to consider (default: 4)
  - `:prefix_weight` - Weight factor for the prefix bonus (default: 0.1)

  ## Examples

      iex> ExNlp.Similarity.jaro_winkler_similarity("martha", "marhta")
      0.9611111111111111

      iex> ExNlp.Similarity.jaro_winkler_similarity("dwayne", "duane")
      0.84

      iex> ExNlp.Similarity.jaro_winkler_similarity("hello", "helo", prefix_length: 2)
      0.9333333333333333
  """
  @spec jaro_winkler_similarity(String.t(), String.t(), keyword()) :: float()
  def jaro_winkler_similarity(s1, s2, opts \\ [])
      when is_binary(s1) and is_binary(s2) do
    prefix_length = Keyword.get(opts, :prefix_length, 4)
    prefix_weight = Keyword.get(opts, :prefix_weight, 0.1)

    jaro = jaro_similarity(s1, s2)

    if jaro < 0.0 or prefix_length == 0 or prefix_weight == 0.0 do
      jaro
    else
      common_prefix = count_common_prefix(s1, s2, prefix_length)
      jaro + (prefix_weight * common_prefix * (1.0 - jaro))
    end
  end

  defp find_matches(s1, s2, match_window) do
    len1 = String.length(s1)
    len2 = String.length(s2)
    g1 = String.graphemes(s1)
    g2 = String.graphemes(s2)

    # Track which characters in s2 have been matched
    s2_matched = for _ <- 1..len2, do: false
    s1_matched = for _ <- 1..len1, do: false

    # Find matches in s1
    {s2_matched, s1_matched, matches} =
      Enum.reduce(0..(len1 - 1), {s2_matched, s1_matched, 0}, fn i, {s2_matched_acc, s1_matched_acc, match_count} ->
        char = Enum.at(g1, i)

        # Search window: [max(0, i-window) .. min(len2-1, i+window)]
        start_idx = max(0, i - match_window)
        end_idx = min(len2 - 1, i + match_window)

        case find_first_match_in_window(g2, char, start_idx, end_idx, s2_matched_acc) do
          {_idx, updated_s2_matched} ->
            updated_s1_matched = List.update_at(s1_matched_acc, i, fn _ -> true end)
            {updated_s2_matched, updated_s1_matched, match_count + 1}

          nil ->
            {s2_matched_acc, s1_matched_acc, match_count}
        end
      end)

    # Collect matched characters for transposition counting
    matched_chars = extract_matched_characters(g1, g2, s1_matched, s2_matched, len1, len2)
    transpositions = count_transposition_pairs(matched_chars)

    {matches, transpositions}
  end

  defp find_first_match_in_window(chars, target, start_idx, end_idx, matched_flags) do
    Enum.reduce_while(start_idx..end_idx, nil, fn idx, acc ->
      char = Enum.at(chars, idx)
      is_matched = Enum.at(matched_flags, idx)

      if char == target and not is_matched do
        updated_flags = List.update_at(matched_flags, idx, fn _ -> true end)
        {:halt, {idx, updated_flags}}
      else
        {:cont, acc}
      end
    end)
    |> case do
      nil -> nil
      result -> result
    end
  end

  defp extract_matched_characters(g1, g2, s1_matched, s2_matched, len1, len2) do
    {chars1, _} =
      Enum.reduce(0..(len1 - 1), {[], 0}, fn i, {acc, pos} ->
        if Enum.at(s1_matched, i) do
          {[Enum.at(g1, i) | acc], pos + 1}
        else
          {acc, pos}
        end
      end)

    {chars2, _} =
      Enum.reduce(0..(len2 - 1), {[], 0}, fn i, {acc, pos} ->
        if Enum.at(s2_matched, i) do
          {[Enum.at(g2, i) | acc], pos + 1}
        else
          {acc, pos}
        end
      end)

    {Enum.reverse(chars1), Enum.reverse(chars2)}
  end

  defp count_transposition_pairs({chars1, chars2}) do
    min_len = min(length(chars1), length(chars2))

    Enum.reduce(0..(min_len - 1), 0, fn i, count ->
      if Enum.at(chars1, i) != Enum.at(chars2, i) do
        count + 1
      else
        count
      end
    end)
  end

  defp count_transpositions(_s1, _s2, _match_window, transpositions) do
    # Transpositions are already counted in find_matches
    transpositions
  end

  defp count_common_prefix(s1, s2, max_len) do
    g1 = String.graphemes(s1)
    g2 = String.graphemes(s2)
    min_len = min(min(length(g1), length(g2)), max_len)

    count_common_prefix_chars(g1, g2, 0, min_len, 0)
  end

  defp count_common_prefix_chars(_g1, _g2, idx, max_idx, count) when idx >= max_idx, do: count

  defp count_common_prefix_chars(g1, g2, idx, max_idx, count) do
    char1 = Enum.at(g1, idx)
    char2 = Enum.at(g2, idx)

    if char1 == char2 do
      count_common_prefix_chars(g1, g2, idx + 1, max_idx, count + 1)
    else
      count
    end
  end
end
