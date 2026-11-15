require "test_helper"

class ProfessionalSearchTest < ActiveSupport::TestCase
  test "returns only published professionals" do
    search = ProfessionalSearch.new(nil)

    assert_includes search.results, professionals(:juliana)
    assert_not_includes search.results, professionals(:marina)
  end

  test "filters by the ransack query" do
    search = ProfessionalSearch.new({ specialties_or_bio_i_cont: "Neuropsicologia" })

    assert_includes search.results, professionals(:helena)
    assert_not_includes search.results, professionals(:juliana)
  end

  test "is not filtering without a query" do
    assert_not ProfessionalSearch.new(nil).filtering?
  end

  test "is not filtering when every field is blank" do
    assert_not ProfessionalSearch.new({ specialties_or_bio_i_cont: "", gender_eq: "" }).filtering?
  end

  test "is filtering when a field has a value" do
    assert ProfessionalSearch.new({ specialties_or_bio_i_cont: "TCC" }).filtering?
  end

  test "lists each specialty of published professionals once, sorted" do
    options = ProfessionalSearch.new(nil).specialty_options

    assert_includes options, "Neuropsicologia"
    assert_equal options.uniq.sort, options
  end

  test "leaves out specialties only unpublished professionals have" do
    professionals(:marina).update!(specialties: "Especialidade sem perfil publicado")

    assert_not_includes ProfessionalSearch.new(nil).specialty_options, "Especialidade sem perfil publicado"
  end

  test "selected prices default to the published price range" do
    search = ProfessionalSearch.new(nil)

    assert_equal search.price_floor, search.selected_min_price
    assert_equal search.price_ceiling, search.selected_max_price
  end

  test "selected prices come from the query when given" do
    search = ProfessionalSearch.new({ session_price_cents_gteq: "19000", session_price_cents_lteq: "23000" })

    assert_equal 19_000, search.selected_min_price
    assert_equal 23_000, search.selected_max_price
  end

  test "shows only the professionals the patient liked when asked" do
    patients(:camila).favorites.create!(professional: professionals(:helena))

    search = ProfessionalSearch.new({ favorited: "1" }, patient: patients(:camila))

    assert search.favorites_only?
    assert_includes search.results, professionals(:helena)
    assert_not_includes search.results, professionals(:juliana)
  end

  test "ignores the liked filter without a patient" do
    search = ProfessionalSearch.new({ favorited: "1" })

    assert_not search.favorites_only?
    assert_includes search.results, professionals(:juliana)
  end
end
