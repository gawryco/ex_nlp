defmodule ExNlp.Tokenizer.ExceptionsTest do
  use ExUnit.Case

  alias ExNlp.Tokenizer.Exceptions

  setup do
    # Clear any runtime exceptions before each test
    Exceptions.clear_all()
    :ok
  end

  describe "lookup/2" do
    test "finds static contractions" do
      assert Exceptions.lookup("can't", :english) == ["can", "'t"]
      assert Exceptions.lookup("don't", :english) == ["do", "n't"]
      assert Exceptions.lookup("won't", :english) == ["will", "n't"]
    end

    test "is case insensitive" do
      assert Exceptions.lookup("CAN'T", :english) == ["can", "'t"]
      assert Exceptions.lookup("Don'T", :english) == ["do", "n't"]
    end

    test "finds abbreviations" do
      assert Exceptions.lookup("u.k.", :english) == ["u.k."]
      assert Exceptions.lookup("etc.", :english) == ["etc."]
    end

    test "returns nil for non-existent words" do
      assert Exceptions.lookup("nonexistent", :english) == nil
    end

    test "finds runtime-added exceptions" do
      Exceptions.add("gonna", ["gon", "na"], :english)
      assert Exceptions.lookup("gonna", :english) == ["gon", "na"]
    end

    test "runtime exceptions take precedence over static" do
      # First check static exception
      assert Exceptions.lookup("can't", :english) == ["can", "'t"]

      # Override it
      Exceptions.add("can't", ["cannot"], :english)
      assert Exceptions.lookup("can't", :english) == ["cannot"]
    end
  end

  describe "add/3" do
    test "adds custom exception" do
      assert :ok = Exceptions.add("gonna", ["gon", "na"], :english)
      assert Exceptions.lookup("gonna", :english) == ["gon", "na"]
    end

    test "is case insensitive" do
      Exceptions.add("GONNA", ["gon", "na"], :english)
      assert Exceptions.lookup("gonna", :english) == ["gon", "na"]
      assert Exceptions.lookup("GONNA", :english) == ["gon", "na"]
    end

    test "supports multiple languages" do
      Exceptions.add("hola", ["ho", "la"], :spanish)
      assert Exceptions.lookup("hola", :spanish) == ["ho", "la"]
      assert Exceptions.lookup("hola", :english) == nil
    end
  end

  describe "remove/2" do
    test "removes runtime exception" do
      Exceptions.add("gonna", ["gon", "na"], :english)
      assert Exceptions.lookup("gonna", :english) == ["gon", "na"]

      assert :ok = Exceptions.remove("gonna", :english)
      assert Exceptions.lookup("gonna", :english) == nil
    end

    test "cannot remove static exceptions" do
      # Static exception still exists after "removal"
      Exceptions.remove("can't", :english)
      assert Exceptions.lookup("can't", :english) == ["can", "'t"]
    end
  end

  describe "clear/1" do
    test "clears all runtime exceptions for language" do
      Exceptions.add("gonna", ["gon", "na"], :english)
      Exceptions.add("wanna", ["wan", "na"], :english)
      Exceptions.add("hola", ["ho", "la"], :spanish)

      Exceptions.clear(:english)

      assert Exceptions.lookup("gonna", :english) == nil
      assert Exceptions.lookup("wanna", :english) == nil
      assert Exceptions.lookup("hola", :spanish) == ["ho", "la"]  # Spanish still exists
    end
  end

  describe "clear_all/0" do
    test "clears all runtime exceptions" do
      Exceptions.add("gonna", ["gon", "na"], :english)
      Exceptions.add("hola", ["ho", "la"], :spanish)

      Exceptions.clear_all()

      assert Exceptions.lookup("gonna", :english) == nil
      assert Exceptions.lookup("hola", :spanish) == nil

      # Static exceptions still work
      assert Exceptions.lookup("can't", :english) == ["can", "'t"]
    end
  end

  describe "all/1" do
    test "returns static exceptions" do
      all = Exceptions.all(:english)
      assert is_map(all)
      assert Map.get(all, "can't") == ["can", "'t"]
    end

    test "includes runtime exceptions" do
      Exceptions.add("gonna", ["gon", "na"], :english)

      all = Exceptions.all(:english)
      assert Map.get(all, "gonna") == ["gon", "na"]
      assert Map.get(all, "can't") == ["can", "'t"]
    end

    test "runtime exceptions override static" do
      Exceptions.add("can't", ["cannot"], :english)

      all = Exceptions.all(:english)
      assert Map.get(all, "can't") == ["cannot"]
    end
  end
end
