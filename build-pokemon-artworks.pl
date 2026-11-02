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

my $json = JSON::PP->new->utf8->canonical->encode({
    source=>'PokeAPI sprites / official-artwork',
    artworks=>\%artworks,
});
open my $out, '>:raw', 'pokemon-artworks.js' or die "Cannot write artwork index: $!";
print {$out} "window.POKEMON_ARTWORKS=$json;\n";
close $out;
print scalar(keys %artworks), " local artwork mappings\n";
