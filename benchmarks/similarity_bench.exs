defmodule SimilarityBench do
  @moduledoc """
  Benchmarks for string similarity algorithms.

  Compares different implementations of Levenshtein distance and
  Jaro/Jaro-Winkler similarity metrics.
  """

  # Test pairs for benchmarking
  @test_pairs [
    {"kitten", "sitting"},
    {"house", "horses"},
    {"algorithm", "alogrithm"},
    {"abcdefghij", "bcdefghijk"},
    {"", "abc"},
    {"abc", "abc"},
    {"short", "very long string for testing"},
    {"The quick brown fox", "The quick brown fox jumps"},
    {"programming", "programmer"},
    {"similarity", "similar"}
  ]

  # Longer strings for performance testing
  @long_strings [
    {"This is a much longer string that will test the performance of the algorithms",
     "This is a much longer string that will test the performance of different algorithms"},
    {"Natural language processing is a fascinating field of study",
     "Natural language processing and understanding is fascinating"},
    {"Machine learning algorithms require substantial computational resources",
     "Machine learning and deep learning algorithms require resources"}
  ]

  def run do
    IO.puts("\n" <> String.duplicate("=", 80))
    IO.puts("STRING SIMILARITY ALGORITHM BENCHMARKS")
    IO.puts(String.duplicate("=", 80) <> "\n")

    run_levenshtein_benchmarks()
    run_jaro_benchmarks()
  end

  defp run_levenshtein_benchmarks do
    IO.puts(String.duplicate("-", 80))
    IO.puts("LEVENSHTEIN DISTANCE BENCHMARKS")
    IO.puts(String.duplicate("-", 80) <> "\n")

    # Short string benchmarks
    IO.puts("Short strings:")
    Benchee.run(
      %{
        "Matrix-based (default)" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein(s1, s2)
          end)
        end,
        "Tabulated (array-based)" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein_tabulated(s1, s2)
          end)
        end,
        "Compact (space-optimized)" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein_compact(s1, s2)
          end)
        end
      },
      time: 5,
      warmup: 2,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )

    # Long string benchmarks
    IO.puts("\nLong strings:")
    Benchee.run(
      %{
        "Matrix-based (default)" => fn ->
          Enum.each(@long_strings, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein(s1, s2)
          end)
        end,
        "Tabulated (array-based)" => fn ->
          Enum.each(@long_strings, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein_tabulated(s1, s2)
          end)
        end,
        "Compact (space-optimized)" => fn ->
          Enum.each(@long_strings, fn {s1, s2} ->
            ExNlp.Similarity.levenshtein_compact(s1, s2)
          end)
        end
      },
      time: 5,
      warmup: 2,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )

    # Single pair comparison
    {s1, s2} = List.first(@test_pairs)
    IO.puts("\nSingle pair (#{inspect(s1)} vs #{inspect(s2)}):")
    Benchee.run(
      %{
        "Matrix-based (default)" => fn ->
          ExNlp.Similarity.levenshtein(s1, s2)
        end,
        "Tabulated (array-based)" => fn ->
          ExNlp.Similarity.levenshtein_tabulated(s1, s2)
        end,
        "Compact (space-optimized)" => fn ->
          ExNlp.Similarity.levenshtein_compact(s1, s2)
        end
      },
      time: 10,
      warmup: 3,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end

  defp run_jaro_benchmarks do
    IO.puts("\n" <> String.duplicate("-", 80))
    IO.puts("JARO & JARO-WINKLER SIMILARITY BENCHMARKS")
    IO.puts(String.duplicate("-", 80) <> "\n")

    # Jaro benchmarks
    IO.puts("Jaro similarity:")
    Benchee.run(
      %{
        "Jaro similarity" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.jaro_similarity(s1, s2)
          end)
        end
      },
      time: 5,
      warmup: 2,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )

    # Jaro-Winkler benchmarks
    IO.puts("\nJaro-Winkler similarity (default options):")
    Benchee.run(
      %{
        "Jaro-Winkler (default)" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.jaro_winkler_similarity(s1, s2)
          end)
        end,
        "Jaro-Winkler (custom prefix)" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.jaro_winkler_similarity(s1, s2, prefix_length: 2, prefix_weight: 0.15)
          end)
        end
      },
      time: 5,
      warmup: 2,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )

    # Comparison between Jaro and Jaro-Winkler
    IO.puts("\nJaro vs Jaro-Winkler comparison:")
    Benchee.run(
      %{
        "Jaro similarity" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.jaro_similarity(s1, s2)
          end)
        end,
        "Jaro-Winkler similarity" => fn ->
          Enum.each(@test_pairs, fn {s1, s2} ->
            ExNlp.Similarity.jaro_winkler_similarity(s1, s2)
          end)
        end
      },
      time: 5,
      warmup: 2,
      memory_time: 2,
      reduction_time: 2,
      formatters: [Benchee.Formatters.Console]
    )
  end
end

SimilarityBench.run()
