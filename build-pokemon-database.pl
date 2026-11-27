use strict;
use utf8;
use warnings;
use Encode qw(decode);
use JSON::PP;
use MIME::Base64 qw(encode_base64);

my @block_position = (
    [0,1,2,3], [0,1,3,2], [0,2,1,3], [0,3,1,2],
    [0,2,3,1], [0,3,2,1], [1,0,2,3], [1,0,3,2],
    [2,0,1,3], [3,0,1,2], [2,0,3,1], [3,0,2,1],
    [1,2,0,3], [1,3,0,2], [2,1,0,3], [3,1,0,2],
    [2,3,0,1], [3,2,0,1], [1,2,3,0], [1,3,2,0],
    [2,1,3,0], [3,1,2,0], [2,3,1,0], [3,2,1,0],
);

sub u16 { unpack('v', substr($_[0], $_[1], 2)) }

sub decrypt_pk7 {
    my ($data) = @_;
    return unless length($data) >= 0xE8;
    if (u16($data, 0xC8) != 0 || u16($data, 0x58) != 0) {
        my $ec = unpack('V', substr($data, 0, 4));
        my $seed = $ec;
        for (my $offset = 8; $offset < 0xE8; $offset += 2) {
            $seed = ($seed * 0x41C64E6D + 0x6073) & 0xFFFFFFFF;
            substr($data, $offset, 2, pack('v', u16($data, $offset) ^ (($seed >> 16) & 0xFFFF)));
        }
        my $shuffle_index = (($ec >> 13) & 31) % 24;
        my @blocks = map { substr($data, 8 + $_ * 56, 56) } 0..3;
        my @perm = (0..3);
        my @slot = (0..3);
        for my $i (0..2) {
            my $desired = $block_position[$shuffle_index][$i];
            my $j = $slot[$desired];
            next if $j == $i;
            @blocks[$i, $j] = @blocks[$j, $i];
            my $block_at_i = $perm[$i];
            $perm[$j] = $block_at_i;
            $slot[$block_at_i] = $j;
        }
        substr($data, 8, 224, join('', @blocks));
    }
    return {
        plaintext => $data,
        dex => u16($data, 0x08),
        item => u16($data, 0x0A),
        ability => ord(substr($data, 0x14, 1)),
        nature => ord(substr($data, 0x1C, 1)),
        form => ord(substr($data, 0x1D, 1)) >> 3,
        moves => [map { u16($data, $_) } (0x5A, 0x5C, 0x5E, 0x60)],
        version => ord(substr($data, 0xDF, 1)),
    };
}

my %version_names = (
    1=>'藍寶石',2=>'紅寶石',3=>'綠寶石',4=>'火紅',5=>'葉綠',7=>'心金',8=>'魂銀',
    10=>'鑽石',11=>'珍珠',12=>'白金',15=>'寶可夢 XD／圓形競技場',
    20=>'白',21=>'黑',22=>'白 2',23=>'黑 2',24=>'X',25=>'Y',
    26=>'寶石版 Alpha',27=>'寶石版 Omega',30=>'太陽',31=>'月亮',
    32=>'究極之日',33=>'究極之月',34=>'Pokémon GO',
    35=>'VC 紅',36=>'VC 綠／藍',37=>'VC 藍',38=>'VC 黃',
    39=>'VC 金',40=>'VC 銀',41=>'VC 水晶',
);
my %form_names = (
    19=>{0=>'一般形態',1=>'阿羅拉形態'},20=>{0=>'一般形態',1=>'阿羅拉形態'},
    25=>{0=>'一般形態',1=>'原始帽子',2=>'豐緣帽子',3=>'神奧帽子',4=>'合眾帽子',5=>'卡洛斯帽子',6=>'阿羅拉帽子',7=>'就決定是你了帽子'},
    26=>{0=>'一般形態',1=>'阿羅拉形態'},27=>{0=>'一般形態',1=>'阿羅拉形態'},28=>{0=>'一般形態',1=>'阿羅拉形態'},
    37=>{0=>'一般形態',1=>'阿羅拉形態'},38=>{0=>'一般形態',1=>'阿羅拉形態'},
    50=>{0=>'一般形態',1=>'阿羅拉形態'},51=>{0=>'一般形態',1=>'阿羅拉形態'},
    52=>{0=>'一般形態',1=>'阿羅拉形態'},53=>{0=>'一般形態',1=>'阿羅拉形態'},
    75=>{0=>'一般形態',1=>'阿羅拉形態'},76=>{0=>'一般形態',1=>'阿羅拉形態'},
    89=>{0=>'一般形態',1=>'阿羅拉形態'},103=>{0=>'一般形態',1=>'阿羅拉形態'},105=>{0=>'一般形態',1=>'阿羅拉形態'},
    386=>{0=>'一般形態',1=>'攻擊形態',2=>'防禦形態',3=>'速度形態'},
    413=>{0=>'草木蓑衣',1=>'砂土蓑衣',2=>'垃圾蓑衣'},
    479=>{0=>'一般形態',1=>'加熱形態',2=>'清洗形態',3=>'結冰形態',4=>'旋轉形態',5=>'切割形態'},
    550=>{0=>'紅條紋',1=>'藍條紋'},585=>{0=>'春天',1=>'夏天',2=>'秋天',3=>'冬天'},
    641=>{0=>'化身形態',1=>'靈獸形態'},642=>{0=>'化身形態',1=>'靈獸形態'},
    645=>{0=>'化身形態',1=>'靈獸形態'},
    658=>{0=>'普通形態',1=>'小智版'},666=>{0=>'草原花紋',18=>'幻彩花紋',19=>'球球花紋'},
    678=>{0=>'雄性',1=>'雌性'},710=>{0=>'普通尺寸',1=>'小尺寸',2=>'大尺寸',3=>'特大尺寸'},
    711=>{0=>'普通尺寸',1=>'小尺寸',2=>'大尺寸',3=>'特大尺寸'},
    741=>{0=>'熱辣熱辣風格',1=>'啪滋啪滋風格',2=>'呼拉呼拉風格',3=>'輕盈輕盈風格'},
    745=>{0=>'白晝形態',1=>'黑夜形態',2=>'黃昏形態'},746=>{0=>'單獨的樣子',1=>'魚群的樣子'},
    774=>{
        0=>'紅色核心',1=>'橙色核心',2=>'黃色核心',3=>'綠色核心',
        4=>'淺藍色核心',5=>'藍色核心',6=>'紫色核心',
        7=>'流星形態（紅色核心）',8=>'流星形態（橙色核心）',
        9=>'流星形態（黃色核心）',10=>'流星形態（綠色核心）',
        11=>'流星形態（淺藍色核心）',12=>'流星形態（藍色核心）',
        13=>'流星形態（紫色核心）',
    },
    778=>{0=>'偽裝的樣子',1=>'現形的樣子'},
    800=>{0=>'普通形態',1=>'日食形態',2=>'月食形態',3=>'究極形態'},
);

my $root = '1-7 database';
opendir(my $dir, $root) or die "Cannot read $root: $!";
my @files = sort grep { /\.pk7\z/i } readdir $dir;
closedir $dir;
my (@records, %species, %options, $mismatches);

for my $raw (@files) {
    my $file = decode('UTF-8', $raw);
    next unless $file =~ /^(\d{3})(?:-(\d{2}))?(?: \x{2605})? - (.+?) - ([A-Fa-f0-9]{12})\.pk7\z/;
    my ($filename_dex, $filename_form, $name) = (0 + $1, defined($2) ? 0 + $2 : 0, $3);
    my $shiny = $file =~ /\x{2605}/ ? 1 : 0;
    my $path = "$root/$raw";
    open my $fh, '<:raw', $path or die "Cannot read $path: $!";
    local $/;
    my $bytes = <$fh>;
    close $fh;
    my $decoded = decrypt_pk7($bytes) || {};
    my $plaintext = delete $decoded->{plaintext};
    my $dex = $decoded->{dex} || $filename_dex;
    my $form = defined $decoded->{form} ? $decoded->{form} : $filename_form;
    $mismatches++ if $dex != $filename_dex;

    my $record = {
        dex=>$dex, form=>$form, name=>$name, shiny=>$shiny, file=>$path,
        itemId=>$decoded->{item}||0, abilityId=>$decoded->{ability}||0,
        natureId=>$decoded->{nature}||0, moveIds=>$decoded->{moves}||[],
        versionId=>$decoded->{version}||0,
    };
    push @records, $record;
    $options{items}{$record->{itemId}}=1;
    $options{abilities}{$record->{abilityId}}=1;
    $options{natures}{$record->{natureId}}=1;
    $options{versions}{$record->{versionId}}=1;
    $options{moves}{$_}=1 for grep { $_ } @{$record->{moveIds}};

    my $pokemon = $species{$dex} ||= {dex=>$dex,name=>$name,name_score=>-100,forms=>{}};
    my $score = ($name =~ /\p{Han}/ ? 2 : 0) - ($name =~ /[\p{Hiragana}\p{Katakana}\p{Hangul}]/ ? 3 : 0);
    if ($score > $pokemon->{name_score}) { $pokemon->{name}=$name; $pokemon->{name_score}=$score }
    my $fd = $pokemon->{forms}{$form} ||= {form=>$form,label=>($form_names{$dex}{$form} // ($form==0 ? '一般形態' : '型態 '.sprintf('%02d',$form))),variants=>{normal=>{count=>0},shiny=>{count=>0}}};
    my $variant = $shiny ? 'shiny' : 'normal';
    my $vd = $fd->{variants}{$variant};
    $vd->{count}++;
    if (!$vd->{sampleData}) { $vd->{sampleFile}=$path; $vd->{sampleData}=encode_base64($plaintext || $bytes,'') }
}

my %traditional_names;
open my $names_fh, '<:raw', 'pokeapi-species-names.csv' or die "Cannot read Traditional Chinese species names: $!";
<$names_fh>;
while (my $line = <$names_fh>) {
    my ($species_id, $language_id, $name) = split /,/, decode('UTF-8', $line), 4;
    next unless defined($language_id) && $language_id == 4 && defined($name);
    $name =~ s/[\r\n]+\z//;
    $traditional_names{0+$species_id} = $name;
}
close $names_fh;

if (my $minior = $species{774}) {
    my $template = $minior->{forms}{7} || (values %{$minior->{forms}})[0];
    for my $form (0..13) {
        next if $minior->{forms}{$form};
        my %variants;
        for my $variant (qw(normal shiny)) {
            my $source = $template->{variants}{$variant} || {};
            $variants{$variant} = {count=>0};
            for my $key (qw(sampleData sampleFile)) {
                $variants{$variant}{$key} = $source->{$key} if $source->{$key};
            }
        }
        $minior->{forms}{$form} = {
            form=>$form,
            label=>$form_names{774}{$form},
            variants=>\%variants,
        };
    }
}

my @species = map {
    my $p=$_;
    {dex=>$p->{dex},name=>($traditional_names{$p->{dex}} // $p->{name}),forms=>[map {$p->{forms}{$_}} sort {$a<=>$b} keys %{$p->{forms}}]}
} sort {$a->{dex}<=>$b->{dex}} values %species;
my %version_options = map { $_ => {id=>0+$_, name=>$version_names{$_} // "版本 $_"} } sort {$a<=>$b} keys %{$options{versions}};
sub text_table {
    my ($path) = @_;
    open my $fh, '<:raw', $path or die "Cannot read $path: $!";
    local $/;
    my $text = decode('UTF-8', <$fh>);
    close $fh;
    return [split /\r?\n/, $text];
}
my $item_names = text_table('pkhex-items-zh-Hant.txt');
my $ability_names = text_table('pkhex-abilities-zh-Hant.txt');
my $move_names = text_table('pkhex-moves-zh-Hant.txt');
my %db_options = (
    items=>[map {{id=>0+$_,name=>($item_names->[$_] // "未知道具 $_")}} sort {$a<=>$b} keys %{$options{items}||{}}],
    abilities=>[map {{id=>0+$_,name=>($ability_names->[$_] // "未知特性 $_")}} sort {$a<=>$b} keys %{$options{abilities}||{}}],
    natures=>[sort {$a<=>$b} keys %{$options{natures}||{}}],
    moves=>[map {{id=>0+$_,name=>($move_names->[$_] // "未知招式 $_")}} sort {$a<=>$b} keys %{$options{moves}||{}}],
);
my $json = JSON::PP->new->utf8->canonical->encode({
    source=>$root, species=>\@species, records=>\@records,
    options=>\%db_options, versions=>[map {$version_options{$_}} sort {$a<=>$b} keys %version_options],
});
open my $out, '>:raw', 'pokemon-database.js' or die "Cannot write pokemon-database.js: $!";
print {$out} "window.POKEMON_DATABASE=$json;\n";
close $out;
print scalar(@records), ' PK7 records; ', scalar(@species), ' species; ', ($mismatches||0), " filename/decrypted species mismatches\n";
