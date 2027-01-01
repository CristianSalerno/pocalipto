#!/usr/bin/perl
# Tabla (mediana de las pasadas) de lo que midió medir_pc.sh:  tabla_pc.pl CARPETA
use strict; use warnings;
my %d; my @campos = qw(fps fps_1_peor ms_peor_fotograma tirones_25ms ms_gpu ms_proceso ms_fisica llamadas_dibujo primitivas);
for my $f (glob("\"$ARGV[0]\"/*.json")) {
	my ($version, $calidad, $caso) = $f =~ m{([^/]+)__(\w+?)__(\w+?)__\d+\.json$} or next;
	open my $h, '<', $f or next; local $/; my $t = <$h>;
	for my $c (@campos) { push @{$d{"$calidad $caso"}{$version}{$c}}, $1 if $t =~ /"$c":\s*([\d.]+)/; }
}
sub med { my @a = sort { $a <=> $b } @{$_[0] || []}; return @a ? ($a[int($#a/2)] + $a[int(@a/2)]) / 2 : 0 }
print "| caso | version | " . join(" | ", @campos) . " |\n|" . "---|" x (@campos + 2) . "\n";
for my $caso (sort keys %d) {
	for my $v (sort keys %{$d{$caso}}) {
		print "| $caso | $v | " . join(" | ", map { sprintf("%.6g", med($d{$caso}{$v}{$_})) } @campos) . " |\n";
	}
}
