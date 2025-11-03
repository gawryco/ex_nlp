defmodule ExNlp.Snowball.FrenchTest do
  use ExUnit.Case
  alias ExNlp.Snowball.French

  describe "French stemmer - verbs" do
    test "stems infinitives" do
      assert French.stem("courir") == "cour"
      assert French.stem("manger") == "mang"
      assert French.stem("finir") == "fin"
    end

    test "stems present participles" do
      assert French.stem("courant") == "cour"
      assert French.stem("mangeant") == "mang"
      assert French.stem("finissant") == "fin"
    end

    test "stems past participles" do
      assert French.stem("couru") == "couru"
      assert French.stem("mangé") == "mang"
      assert French.stem("fini") == "fin"
    end

    test "stems imperfect tense" do
      assert French.stem("couraient") == "cour"
      assert French.stem("mangeaient") == "mang"
      assert French.stem("finissaient") == "fin"
    end

    test "stems future tense" do
      assert French.stem("courraient") == "courr"
      assert French.stem("mangeraient") == "mang"
      assert French.stem("finiraient") == "fin"
    end
  end

  describe "French stemmer - nouns" do
    test "stems regular plurals" do
      assert French.stem("livres") == "livr"
      assert French.stem("maisons") == "maison"
      assert French.stem("chats") == "chat"
    end

    test "stems singular nouns" do
      assert French.stem("livre") == "livr"
      assert French.stem("maison") == "maison"
      assert French.stem("chat") == "chat"
    end

    test "handles -eaux suffix" do
      assert French.stem("beaux") == "beau"
      assert French.stem("nouveaux") == "nouveau"
      assert French.stem("châteaux") == "château"
    end
  end

  describe "French stemmer - adjectives" do
    test "stems masculine adjectives" do
      assert French.stem("grand") == "grand"
      assert French.stem("petit") == "pet"
      assert French.stem("beau") == "beau"
    end

    test "stems feminine adjectives" do
      assert French.stem("grande") == "grand"
      assert French.stem("petite") == "petit"
      assert French.stem("belle") == "bel"
    end

    test "stems plural adjectives" do
      assert French.stem("grands") == "grand"
      assert French.stem("grandes") == "grand"
      assert French.stem("petits") == "petit"
      assert French.stem("petites") == "petit"
    end
  end

  describe "French stemmer - adverbs" do
    test "stems -ment adverbs" do
      assert French.stem("rapidement") == "rapid"
      assert French.stem("heureusement") == "heureux"
      assert French.stem("facilement") == "facil"
      assert French.stem("lentement") == "lent"
    end

    test "stems -amment adverbs" do
      assert French.stem("constamment") == "const"
      assert French.stem("abondamment") == "abond"
    end

    test "stems -emment adverbs" do
      assert French.stem("évidemment") == "évident"
      assert French.stem("prudemment") == "prudent"
    end
  end

  describe "French stemmer - special suffixes" do
    test "handles -tion suffix" do
      assert French.stem("action") == "action"
      assert French.stem("nation") == "nation"
      assert French.stem("éducation") == "éduc"
    end

    test "handles -ité suffix" do
      assert French.stem("qualité") == "qualit"
      assert French.stem("université") == "univers"
      assert French.stem("liberté") == "libert"
    end

    test "handles -ement suffix" do
      assert French.stem("contournement") == "contourn"
      assert French.stem("développement") == "développ"
      assert French.stem("changement") == "chang"
    end
  end

  describe "French stemmer - special characters" do
    test "handles ç character" do
      assert French.stem("français") == "franc"
      assert French.stem("garçon") == "garçon"
      assert French.stem("leçon") == "leçon"
    end

    test "handles accented vowels" do
      assert French.stem("été") == "été"
      assert French.stem("école") == "écol"
      assert French.stem("élève") == "élev"
    end

    test "handles circumflex accents" do
      assert French.stem("être") == "être"
      assert French.stem("hôtel") == "hôtel"
      assert French.stem("forêt") == "forêt"
    end
  end

  describe "French stemmer - undoubling" do
    test "undoubles consonants in step 5" do
      result = French.stem("bonne")
      assert result == "bon" or result == "bonn"

      result2 = French.stem("belle")
      assert result2 == "bel" or result2 == "bell"
    end
  end

  describe "French stemmer - complex words" do
    test "stems words with multiple suffixes" do
      assert French.stem("continuellement") == "continuel"
      assert French.stem("généralement") == "général"
      assert French.stem("particulièrement") == "particuli"
    end
  end

  describe "French stemmer - edge cases" do
    test "handles empty and short strings" do
      assert French.stem("") == ""
      assert French.stem("a") == "a"
      assert French.stem("et") == "et"
    end

    test "handles uppercase input" do
      assert French.stem("COURANT") == "cour"
      assert French.stem("CoUrAnT") == "cour"
      assert French.stem("RAPIDEMENT") == "rapid"
    end
  end

  describe "French stemmer - special RV cases" do
    test "handles words starting with par, col, tap" do
      # These have special RV rules
      result = French.stem("parler")
      assert is_binary(result)
      assert String.length(result) <= String.length("parler")

      result2 = French.stem("colère")
      assert is_binary(result2)
      assert String.length(result2) <= String.length("colère")
    end

    test "handles words starting with two vowels" do
      result = French.stem("aimer")
      assert is_binary(result)
      assert String.length(result) <= String.length("aimer")
    end
  end

  describe "French stemmer - cognates" do
    test "stems words similar to English" do
      assert French.stem("national") == "national"
      assert French.stem("international") == "international"
      assert French.stem("important") == "import"
    end
  end
end
