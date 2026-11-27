use strict;
use warnings;
use utf8;
use Encode qw(decode);
use JSON::PP;

open my $db_fh, '<:raw', 'pokemon-database.js' or die "Cannot read Pokémon database: $!";
my $db_text;
{ local $/; $db_text = decode('UTF-8', <$db_fh>); }
close $db_fh;
$db_text =~ s/^window\.POKEMON_DATABASE=//;
$db_text =~ s/;\s*$//;
my $db = JSON::PP->new->decode($db_text);
my %artworks = map {
    my $dex = $_->{dex};
    $dex => sprintf('assets/pokemon/%03d.png', $dex)
} @{$db->{species}};

# PokeAPI official artwork IDs for Minior. PKHeX form IDs 0–6 are exposed
# core colors; 7–13 are the matching meteor appearances.
my %minior_form_ids = (
    0=>10136, 1=>10137, 2=>10138, 3=>10139, 4=>10140, 5=>10141, 6=>10142,
    7=>774, 8=>10130, 9=>10131, 10=>10132, 11=>10133, 12=>10134, 13=>10135,
);
my %form_artworks = (774=>{
    map { $_ => sprintf('assets/pokemon/minior/%d.png', $minior_form_ids{$_}) }
    sort {$a<=>$b} keys %minior_form_ids
});
my %pikachu_form_files = (
    1=>'form-1.png', 2=>'form-2.png', 3=>'form-3.png', 4=>'form-4.png',
    5=>'form-5.png', 6=>'form-6.png', 7=>'form-07.png',
);
$form_artworks{25} = {
    map { $_ => "assets/pokemon/pikachu/$pikachu_form_files{$_}" }
    sort {$a<=>$b} keys %pikachu_form_files
};

# PokeAPI official-artwork IDs for the alternate forms exposed by the PK7
# sample database. Form 0 continues to use the species' regular artwork.
my %form_image_ids = (
    19=>{1=>10091}, 20=>{1=>10092}, 26=>{1=>10100}, 27=>{1=>10101},
    28=>{1=>10102}, 37=>{1=>10103}, 38=>{1=>10104}, 50=>{1=>10105},
    51=>{1=>10106}, 52=>{1=>10107}, 53=>{1=>10108}, 75=>{1=>10110},
    76=>{1=>10111}, 89=>{1=>10113}, 103=>{1=>10114}, 105=>{1=>10115},
    386=>{1=>10001,2=>10002,3=>10003},
    413=>{1=>10004,2=>10005},
    479=>{1=>10008,2=>10009,3=>10010,4=>10011,5=>10012},
    550=>{1=>10016},
    641=>{1=>10019}, 642=>{1=>10020}, 645=>{1=>10021},
    658=>{1=>10117}, 678=>{1=>10025},
    711=>{1=>10030,2=>10031,3=>10032},
    741=>{1=>10123,2=>10124,3=>10125}, 745=>{1=>10126,2=>10152},
);
for my $dex (keys %form_image_ids) {
    $form_artworks{$dex} = {
        map { $_ => sprintf('assets/pokemon/forms/%d.png', $form_image_ids{$dex}{$_}) }
        sort {$a<=>$b} keys %{$form_image_ids{$dex}}
    };
}

# These cosmetic forms don't have separate PokeAPI official-artwork IDs.
# Use form-specific battle artwork instead of reusing unrelated numeric IDs.
$form_artworks{585} = {
    1=>'assets/pokemon/forms/deerling-summer.gif',
    2=>'assets/pokemon/forms/deerling-autumn.gif',
    3=>'assets/pokemon/forms/deerling-winter.gif',
};
$form_artworks{666} = {
    18=>'assets/pokemon/forms/vivillon-fancy.gif',
    19=>'assets/pokemon/forms/vivillon-pokeball.gif',
};

my %shiny_form_artworks = (25=>{7=>$form_artworks{25}{7}});
for my $dex (keys %form_image_ids) {
    for my $form (keys %{$form_image_ids{$dex}}) {
        my $path = sprintf('assets/pokemon/forms/%d-shiny.png', $form_image_ids{$dex}{$form});
        $shiny_form_artworks{$dex}{$form} = $path if -e $path;
    }
}
$shiny_form_artworks{585} = {
    1=>'assets/pokemon/forms/deerling-summer-shiny.gif',
    2=>'assets/pokemon/forms/deerling-autumn-shiny.gif',
    3=>'assets/pokemon/forms/deerling-winter-shiny.gif',
};
$shiny_form_artworks{666} = {
    18=>'assets/pokemon/forms/vivillon-fancy-shiny.gif',
    19=>'assets/pokemon/forms/vivillon-pokeball-shiny.gif',
};

my $json = JSON::PP->new->utf8->canonical->encode({
    source=>'PokeAPI sprites / official-artwork and Pokémon Showdown sprites',
    artworks=>\%artworks,
    formArtworks=>\%form_artworks,
    shinyFormArtworks=>\%shiny_form_artworks,
    shinyForms=>{774=>'assets/pokemon/minior/shiny.png'},
});
open my $out, '>:raw', 'pokemon-artworks.js' or die "Cannot write artwork index: $!";
print {$out} "window.POKEMON_ARTWORKS=$json;\n";
close $out;
print scalar(keys %artworks), " local artwork mappings\n";
