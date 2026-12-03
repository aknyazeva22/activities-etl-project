-- Staging model for Pays de la Loire "Activités touristiques".
-- Renames source columns to English snake_case, adds is_address_given,
-- keeps only activities with contact details and adds activity_key.
--
-- TODO(ADR-001): the column mapping below still follows the former
-- degustation dataset. Check every source column against the activities
-- schema. Degustation-only columns (wine_appellation, free_tastings,
-- tasting_room, on_site_sales) probably have no equivalent: remove them
-- here and in _paysdelaloire__models.yml, and add the activity columns.

with source as (
    select * from {{ source('paysdelaloire', 'activities') }}
),

renamed as (
    select
        "nomoffre" as offer_name,
        "type" as offer_type,
        "adresse1" as address_line1,
        "adresse1suite" as address_line2,
        "adresse2" as address_line3,
        "adresse3" as address_line4,
        cast("codepostal" as {{ dbt.type_string() }}) as postal_code,
        "commune" as city_name,
        cedex,
        "codeinseecommune" as city_code,
        latitude,
        longitude,
        acces,
        spemplacement as place_description,
        commmob as mobile_phone_number,
        commtel as landline_number,
        commfax as fax,
        commmail as email,
        commweb as website,
        plateformeurl as plateforme_type,
        services,
        equipements as equipments,
        animauxacceptes as animal_acceptance,
        animauxinfo as animal_acceptance_info,
        labels,
        labeltourismehandicap as accessibility_label,
        accueilgroupe as group_acceptance,
        asccategorieprestation as provided_service,
        asctypeiti as type_of_mobile_package,
        asctypesport as sports_activity,
        asctypeculture as activity_type,
        languesparleesaccueil as languages,
        visitelanguesaudio as audio_guide_languages,
        visitelibreenpermanence as regular_self_guided_individual_visits,
        visitedureemoyenne as duration_individual_visit,
        visiteguideeenpermanence as regular_guided_individual_visits,
        visiteguideesurdemande as guided_individual_visit_on_request,
        visitelanguespanneaux as languages_information_panels,
        visitelanguesparlees as languages_of_guided_visits,
        visitecomplinfo as additional_info,
        visitegroupelibreenpermanence as regular_self_guided_group_visits,
        visitegroupepedagogiqueenpermanence as regular_educational_group_visits,
        visitegroupeguideeenpermanence as regular_guided_group_visits,
        visitegroupeguideesurdemande as guided_group_visit_on_request,
        visitedureemoyennegroupe as duration_group_visit,
        asclieuxpratique as activity_locations,
        villedepart as departure_point,
        villearrivee as arrival_point,
        ouverturealannee as year_round,
        ouverturegranule as opening_hours,
        resadirecte as resa_direct,
        resaenligneouinon as online_booking_center,
        resaenligne as online_booking_center_contacts,
        tarifs as prices,
        tarifgratuit as free_rate,
        modepaiement as payments_methods,
        localisation as location,
        departement as department,
        source_row_number,
        ingestion_id,
        ingested_at,
        source_file_name,
        source_system,
        source_hash
    from source
),

filtered as (
    select
        *,
        (
            address_line1 is not null
            or address_line2 is not null
            or address_line3 is not null
            or address_line4 is not null
        ) as is_address_given
    from renamed
    -- keep only activities with at least one contact detail
    where {{ has_contact_info() }}
)

select
    *,
    -- best-effort business key: normalised name + address
    {{ dbt_utils.generate_surrogate_key([
        "lower(trim(coalesce(offer_name, '')))",
        "lower(trim(coalesce(address_line1, '')))",
        "lower(trim(coalesce(address_line2, '')))",
        "lower(trim(coalesce(address_line3, '')))",
        "lower(trim(coalesce(address_line4, '')))",
        "lower(trim(coalesce(postal_code, '')))",
        "lower(trim(coalesce(city_name, '')))",
    ]) }} as activity_key
from filtered
