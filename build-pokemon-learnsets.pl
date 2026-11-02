use strict;
use warnings;
use utf8;
use Encode qw(decode);
use JSON::PP;

sub read_json_file {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Cannot read $path: $!";
    local $/;
    my $text = decode('UTF-8', <$fh>);
    close $fh;
    $text =~ s/^window\.POKEMON_DATABASE=//;
    $text =~ s/;\s*$//;
    return JSON::PP->new->decode($text);
}

my $db = read_json_file('pokemon-database.js');
my %target = map { $_->{dex} => 1 } @{$db->{species}};

open my $species_fh, '<:encoding(UTF-8)', 'pokeapi-species.csv' or die "Cannot read species CSV: $!";
my (%species_growth, %species_gender_rate);
<$species_fh>;
while (my $line = <$species_fh>) {
    chomp $line;
    my ($dex, undef, undef, undef, undef, undef, undef, undef, $gender_rate, undef, undef, undef, undef, undef, $growth_id) = split /,/, $line;
    if ($target{$dex}) {
        $species_growth{$dex} = 0 + $growth_id if defined $growth_id;
        $species_gender_rate{$dex} = 0 + $gender_rate if defined $gender_rate;
    }
}
close $species_fh;

open my $experience_fh, '<:encoding(UTF-8)', 'pokeapi-experience.csv' or die "Cannot read experience CSV: $!";
my %experience;
<$experience_fh>;
while (my $line = <$experience_fh>) {
    chomp $line;
    my ($growth_id, $level, $points) = split /,/, $line;
    $experience{$growth_id}[$level] = 0 + $points;
}
close $experience_fh;

open my $move_info_fh, '<:encoding(UTF-8)', 'pokeapi-moves.csv' or die "Cannot read move info CSV: $!";
my %move_pp;
<$move_info_fh>;
while (my $line = <$move_info_fh>) {
    chomp $line;
    my ($id, undef, undef, undef, undef, $pp) = split /,/, $line;
    $move_pp{$id} = 0 + $pp if defined $pp && length $pp;
}
close $move_info_fh;

open my $pokemon_fh, '<:encoding(UTF-8)', 'pokeapi-pokemon.csv' or die "Cannot read pokemon CSV: $!";
my %pokemon_species;
<$pokemon_fh>;
while (my $line = <$pokemon_fh>) {
    chomp $line;
    my ($pokemon_id, undef, $species_id) = split /,/, $line;
    $pokemon_species{$pokemon_id} = 0 + $species_id if defined $species_id && $target{$species_id};
}
close $pokemon_fh;

open my $abilities_fh, '<:encoding(UTF-8)', 'pokeapi-pokemon-abilities.csv' or die "Cannot read pokemon abilities CSV: $!";
my %species_abilities;
<$abilities_fh>;
while (my $line = <$abilities_fh>) {
    chomp $line;
    my ($pokemon_id, $ability_id, $hidden, $slot) = split /,/, $line;
    my $species_id = $pokemon_species{$pokemon_id};
    next unless defined $species_id;
    my $pkhex_slot = $slot == 3 ? 4 : 1 << ($slot - 1);
    $species_abilities{$species_id}{$ability_id} = $pkhex_slot;
}
close $abilities_fh;

open my $moves_fh, '<:encoding(UTF-8)', 'pokemon_moves.csv' or die "Cannot read pokemon moves CSV: $!";
my %learnsets;
<$moves_fh>;
while (my $line = <$moves_fh>) {
    chomp $line;
    my ($pokemon_id, $group_id, $move_id) = split /,/, $line;
    my $species_id = $pokemon_species{$pokemon_id};
    next unless defined $species_id;
    $learnsets{$species_id}{$group_id}{$move_id} = 1;
}
close $moves_fh;

open my $names_fh, '<:raw', 'pkhex-moves-zh-Hant.txt' or die "Cannot read move names: $!";
local $/;
my $names_text = decode('UTF-8', <$names_fh>);
close $names_fh;
my @move_names = split /\r?\n/, $names_text;
my %all_moves;
for my $dex (keys %learnsets) {
    for my $group (keys %{$learnsets{$dex}}) {
        $all_moves{$_} = 1 for keys %{$learnsets{$dex}{$group}};
    }
}
my @moves = map { {id=>0+$_, name=>$move_names[$_] // "未知招式 $_", pp=>$move_pp{$_} // 1} }
    sort {$a<=>$b} grep { $_ > 0 && $_ < @move_names } keys %all_moves;
my %output = map {
    my $dex = $_;
    $dex => { map {
        my $group = $_;
        $group => [sort {$a<=>$b} map {0+$_} keys %{$learnsets{$dex}{$group}}]
    } keys %{$learnsets{$dex}} }
} sort {$a<=>$b} keys %learnsets;
my %ability_output = map {
    my $dex = $_;
    $dex => [map {{id=>0+$_,slot=>$species_abilities{$dex}{$_}}} sort {$a<=>$b} keys %{$species_abilities{$dex}}]
} sort {$a<=>$b} keys %species_abilities;

my %experience_output = map { $_ => $experience{$_} } keys %experience;
my $json = JSON::PP->new->utf8->canonical->encode({moves=>\@moves, species=>\%output, growth=>\%species_growth, experience=>\%experience_output, abilities=>\%ability_output, genderRate=>\%species_gender_rate});
open my $out, '>:raw', 'pokemon-learnsets.js' or die "Cannot write learnsets: $!";
print {$out} "window.POKEMON_LEARNSETS=$json;\n";
close $out;
print scalar(keys %output), ' species; ', scalar(@moves), " learnable moves across available version groups\n";
