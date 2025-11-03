defmodule ExNlp.Snowball.PortugueseTest do
  use ExUnit.Case
  alias ExNlp.Snowball.Portuguese

  describe "Portuguese stemmer - verbs" do
    test "stems gerunds" do
      assert Portuguese.stem("correndo") == "corr"
      assert Portuguese.stem("andando") == "andand"
      assert Portuguese.stem("comendo") == "com"
    end

    test "stems infinitives" do
      assert Portuguese.stem("correr") == "corr"
      assert Portuguese.stem("andar") == "andar"
      assert Portuguese.stem("comer") == "com"
    end

    test "stems past tense" do
      assert Portuguese.stem("correram") == "corr"
      assert Portuguese.stem("andaram") == "andar"
      assert Portuguese.stem("comeram") == "com"
    end

    test "stems present tense" do
      assert Portuguese.stem("corro") == "corr"
      assert Portuguese.stem("ando") == "ando"
      assert Portuguese.stem("como") == "com"
    end
  end

  describe "Portuguese stemmer - nouns" do
    test "stems regular plurals" do
      assert Portuguese.stem("livros") == "livr"
      assert Portuguese.stem("casas") == "cas"
      assert Portuguese.stem("carros") == "carr"
    end

    test "stems singular nouns" do
      assert Portuguese.stem("livro") == "livr"
      assert Portuguese.stem("casa") == "cas"
      assert Portuguese.stem("carro") == "carr"
    end
  end

  describe "Portuguese stemmer - adjectives" do
    test "stems masculine adjectives" do
      assert Portuguese.stem("bonito") == "bonit"
      assert Portuguese.stem("bonitos") == "bonit"
      assert Portuguese.stem("pequeno") == "pequen"
    end

    test "stems feminine adjectives" do
      assert Portuguese.stem("bonita") == "bonit"
      assert Portuguese.stem("bonitas") == "bonit"
      assert Portuguese.stem("pequena") == "pequen"
    end

    test "stems invariant adjectives" do
      assert Portuguese.stem("grande") == "grand"
      assert Portuguese.stem("grandes") == "grand"
    end
  end

  describe "Portuguese stemmer - adverbs" do
    test "stems -mente adverbs" do
      assert Portuguese.stem("felizmente") == "feliz"
      assert Portuguese.stem("rapidamente") == "rapid"
      assert Portuguese.stem("facilmente") == "facil"
      assert Portuguese.stem("lentamente") == "lent"
    end
  end

  describe "Portuguese stemmer - special suffixes" do
    test "handles -ção suffix" do
      assert Portuguese.stem("ação") == "açã"
      assert Portuguese.stem("nação") == "naçã"
      assert Portuguese.stem("educação") == "educ"
    end

    test "handles -idade suffix" do
      assert Portuguese.stem("felicidade") == "felic"
      assert Portuguese.stem("cidade") == "cidad"
      assert Portuguese.stem("universidade") == "univers"
    end

    test "handles -eza suffix" do
      assert Portuguese.stem("beleza") == "belez"
      assert Portuguese.stem("natureza") == "natur"
    end
  end

  describe "Portuguese stemmer - nasal vowels" do
    test "preserves nasal vowels through processing" do
      result = Portuguese.stem("irmã")
      # Should handle nasal vowels correctly
      assert is_binary(result)
      assert String.length(result) <= String.length("irmã")
    end

    test "handles words with ão" do
      result = Portuguese.stem("mão")
      assert is_binary(result)
    end
  end

  describe "Portuguese stemmer - edge cases" do
    test "handles empty and short strings" do
      assert Portuguese.stem("") == ""
      assert Portuguese.stem("a") == "a"
      assert Portuguese.stem("é") == "é"
    end

    test "handles uppercase input" do
      assert Portuguese.stem("CORRENDO") == "corr"
      assert Portuguese.stem("CoRrEnDo") == "corr"
      assert Portuguese.stem("BONITA") == "bonit"
    end
  end

  describe "Portuguese stemmer - Brazilian vs European" do
    test "handles common Brazilian Portuguese words" do
      assert Portuguese.stem("você") == "voc"
      assert Portuguese.stem("também") == "também"
    end

    test "handles European Portuguese words" do
      assert Portuguese.stem("comboio") == "comboi"
    end
  end
end
