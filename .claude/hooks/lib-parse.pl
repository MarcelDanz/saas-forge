#!/usr/bin/perl
# Parse a shell command line (stdin) into segments. Print one JSON object on stdout:
#   { "segments": [ { "argv": [...], "env": [...], "bg": bool, "redirects": [...], "dev": bool, "git": {...} } ],
#     "heredocs": [ "body", ... ] }
# It cuts the heredoc bodies, removes quotes, splits at ; & | && || ( ) and newlines, looks into $(...),
# backticks, "bash -c", and "eval", and drops the prefixes env, nohup, timeout, sudo, VAR=1, and a path before the program.
# The hooks use this output. A word inside a quoted string or a heredoc is data, never a command.
use strict;
use warnings;
use JSON::PP;

binmode(STDIN, ':utf8');
my $cmd = do { local $/; <STDIN> };
$cmd = '' unless defined $cmd;
my @heredocs;
my @segments;

# 1. Cut the heredoc bodies. Keep every other line.
{
    my @lines = split /\n/, $cmd, -1;
    my @out;
    while (@lines) {
        my $line = shift @lines;
        my @marks;
        while ($line =~ /(?<!<)<<(-?)[ \t]*(?:'([^']+)'|"([^"]+)"|([A-Za-z_][A-Za-z0-9_]*))/g) {
            push @marks, [ $1, defined $2 ? $2 : defined $3 ? $3 : $4 ];
        }
        $line =~ s/(?<!<)<<-?[ \t]*(?:'[^']+'|"[^"]+"|[A-Za-z_][A-Za-z0-9_]*)//g;
        push @out, $line;
        for my $m (@marks) {
            my ($dash, $delim) = @$m;
            my @body;
            while (@lines) {
                my $l = shift @lines;
                my $t = $l;
                $t =~ s/^\t+// if $dash;
                last if $t eq $delim;
                push @body, $l;
            }
            push @heredocs, join("\n", @body);
        }
    }
    $cmd = join("\n", @out);
}

sub grab_paren {    # grab_paren(\@chars, $start): text up to the matching ")" and the index after it
    my ($chars, $i) = @_;
    my $depth = 1;
    my $inner = '';
    while ($i < @$chars) {
        my $c = $chars->[$i];
        if ($c eq '(') { $depth++ }
        elsif ($c eq ')') { $depth--; last if $depth == 0 }
        $inner .= $c;
        $i++;
    }
    return ($inner, $i + 1);
}

sub is_dev {    # is this program a server or a watcher that never ends?
    my @a   = @_;
    my $cmd = shift @a;
    return 0 unless defined $cmd;
    my %runner = map { $_ => 1 } qw(pnpm npm yarn bun pnpx bunx npx);
    my %optarg = map { $_ => 1 } qw(--filter -F --dir -C --prefix --workspace -w --cwd --registry);
    if ($runner{$cmd}) {
        while (@a) {
            if ($optarg{ $a[0] }) { shift @a; shift @a; next }
            if ($a[0] =~ /^-/) { shift @a; next }
            last;
        }
        return 0 unless @a;
        my $first = shift @a;
        if ($first =~ /^(run|run-script|exec|dlx|x)$/) {
            while (@a && $a[0] =~ /^-/) { shift @a }
            return 0 unless @a;
            $first = shift @a;
        }
        return 1 if $first =~ /^(dev|preview|start|serve|watch)$/;
        return is_dev($first, @a) if $first =~ /^(vite|svelte-kit|tauri|vitest|playwright|stripe|docker|docker-compose)$/;
        return 0;
    }
    if ($cmd eq 'vite')       { return (($a[0] // '') =~ /^(build|optimize|--help|-h|--version|-v)$/) ? 0 : 1 }
    if ($cmd eq 'svelte-kit') { return (($a[0] // '') =~ /^(dev|preview)$/) ? 1 : 0 }
    if ($cmd eq 'tauri')      { return (($a[0] // '') eq 'dev') ? 1 : 0 }
    if ($cmd eq 'cargo')      { return ((($a[0] // '') eq 'tauri') && (($a[1] // '') eq 'dev')) ? 1 : 0 }
    if ($cmd eq 'vitest')     { return (join(' ', @a) =~ /(^|\s)(run|--run|--watch=false|bench)(\s|$)/) ? 0 : 1 }
    if ($cmd eq 'playwright') { return (($a[0] // '') =~ /^(show-report|codegen)$/ || join(' ', @a) =~ /(^|\s)--ui(\s|$)/) ? 1 : 0 }
    if ($cmd eq 'stripe')     { return (($a[0] // '') eq 'listen') ? 1 : 0 }
    if ($cmd eq 'docker' || $cmd eq 'docker-compose') {
        my $s = join(' ', @a);
        return 0 unless $s =~ /(^|\s)up(\s|$)/;
        return ($s =~ /(^|\s)(-d|--detach|--wait)(\s|$)/) ? 0 : 1;
    }
    return 0;
}

sub git_info {    # git_info(@argv_after_git)
    my @argv = @_;
    my ($i, @global) = (0);
    while ($i < @argv) {
        my $t = $argv[$i];
        if ($t =~ /^(-C|-c|--git-dir|--work-tree|--namespace|--exec-path|--super-prefix|--config-env)$/) {
            push @global, $t, ($argv[ $i + 1 ] // '');
            $i += 2;
            next;
        }
        if ($t =~ /^-/) { push @global, $t; $i++; next }
        last;
    }
    my $sub  = $argv[$i] // '';
    my @args = $i + 1 <= $#argv ? @argv[ $i + 1 .. $#argv ] : ();
    my ($short, $fvalue, @long, @msgs) = ('', '');
    for (my $k = 0; $k < @args; $k++) {
        my $t = $args[$k];
        last if $t eq '--';
        if ($t =~ /^--message(?:=(.*))?$/s) {
            push @msgs, defined $1 ? $1 : ($args[ ++$k ] // '');
            push @long, '--message';
            next;
        }
        if ($t =~ /^--file(?:=(.*))?$/s) {
            $fvalue = defined $1 ? $1 : ($args[ ++$k ] // '');
            push @long, '--file';
            next;
        }
        if ($t =~ /^--/) { push @long, $t; next }
        if ($t =~ /^-[A-Za-z]/) {
            my @cs = split //, substr($t, 1);
            for (my $c = 0; $c < @cs; $c++) {
                my $ch   = $cs[$c];
                my $rest = $c < $#cs ? join('', @cs[ $c + 1 .. $#cs ]) : '';
                if ($ch eq 'm') {
                    push @msgs, length($rest) ? $rest : ($args[ ++$k ] // '');
                    $short .= 'm';
                    last;
                }
                if ($ch =~ /^[FCct]$/) {
                    my $v = length($rest) ? $rest : ($args[ ++$k ] // '');
                    $fvalue = $v if $ch eq 'F';
                    $short .= $ch;
                    last;
                }
                if ($ch =~ /^[Su]$/) { $short .= $ch; last }
                $short .= $ch;
            }
        }
    }
    return { global => \@global, sub => $sub, args => \@args, short => $short, long => \@long, msgs => \@msgs, fvalue => $fvalue };
}

sub add_segment {
    my ($words, $bg, $depth) = @_;
    my @a = @$words;
    my @env;
    my $changed = 1;
    while (@a && $changed) {
        $changed = 0;
        if ($a[0] =~ /^[A-Za-z_][A-Za-z0-9_]*=/) { push @env, shift @a; $changed = 1; next }
        (my $base = $a[0]) =~ s{.*/}{};
        if ($base =~ /^(env|nohup|command|exec|time|sudo|nice|then|do|else|elif|if|while|until|!|builtin|stdbuf|setsid)$/) {
            shift @a;
            while (@a && $a[0] =~ /^-/) {
                my $o = shift @a;
                shift @a if ($base eq 'sudo' && $o =~ /^-(u|g)$/) || ($base eq 'nice' && $o eq '-n') || ($base eq 'env' && $o eq '-u');
            }
            $changed = 1;
            next;
        }
        if ($base eq 'timeout') {
            shift @a;
            while (@a && $a[0] =~ /^-/) { my $o = shift @a; shift @a if $o =~ /^(-s|-k)$/ }
            shift @a if @a && $a[0] =~ /^[0-9.]+[smhd]?$/;
            $changed = 1;
            next;
        }
    }
    return unless @a;
    my (@argv, @redirects);
    for (my $k = 0; $k < @a; $k++) {
        if ($a[$k] =~ /^[0-9]*(>>?|<)(.*)$/s && $a[$k] !~ /^[0-9]*[<>]&/) {
            my $target = $2;
            $target = $a[ ++$k ] // '' if $target eq '';
            push @redirects, $target;
            next;
        }
        next if $a[$k] =~ /^[0-9]*[<>]&/ || $a[$k] =~ /^&>/;
        push @argv, $a[$k];
    }
    return unless @argv;
    $argv[0] =~ s{.*/}{};
    my %seg = (argv => \@argv, env => \@env, bg => $bg ? JSON::PP::true : JSON::PP::false, redirects => \@redirects);
    $seg{dev} = is_dev(@argv) ? JSON::PP::true : JSON::PP::false;
    $seg{git} = git_info(@argv[ 1 .. $#argv ]) if $argv[0] eq 'git';
    push @segments, \%seg;
    if ($argv[0] =~ /^(bash|sh|zsh|dash|ksh)$/) {
        for (my $k = 1; $k < @argv; $k++) {
            if ($argv[$k] =~ /^-[A-Za-z]*c[A-Za-z]*$/ && defined $argv[ $k + 1 ]) { parse($argv[ $k + 1 ], $depth + 1); last }
        }
    }
    elsif ($argv[0] eq 'eval' && @argv > 1) { parse(join(' ', @argv[ 1 .. $#argv ]), $depth + 1) }
    elsif ($argv[0] eq 'xargs') {
        my @rest = @argv[ 1 .. $#argv ];
        shift @rest while @rest && $rest[0] =~ /^-/;
        add_segment(\@rest, $bg, $depth + 1) if @rest;
    }
}

sub parse {
    my ($s, $depth) = @_;
    return if $depth > 6;
    my @chars = split //, $s;
    my ($i, $n) = (0, scalar @chars);
    my (@words, $word, $inword);
    ($word, $inword) = ('', 0);
    my $flush_word = sub { push @words, $word if $inword; $word = ''; $inword = 0; };
    my $flush_seg  = sub {
        my ($bg) = @_;
        $flush_word->();
        add_segment([@words], $bg, $depth) if @words;
        @words = ();
    };
    while ($i < $n) {
        my $c = $chars[$i];
        if ($c eq "'") {
            $inword = 1;
            $i++;
            while ($i < $n && $chars[$i] ne "'") { $word .= $chars[ $i++ ] }
            $i++;
            next;
        }
        if ($c eq '"') {
            $inword = 1;
            $i++;
            while ($i < $n && $chars[$i] ne '"') {
                if ($chars[$i] eq '\\' && $i + 1 < $n) { $word .= $chars[ $i + 1 ]; $i += 2; next }
                if ($chars[$i] eq '$' && $i + 1 < $n && $chars[ $i + 1 ] eq '(') {
                    my ($inner, $next) = grab_paren(\@chars, $i + 2);
                    parse($inner, $depth + 1);
                    $word .= '$(...)';
                    $i = $next;
                    next;
                }
                if ($chars[$i] eq '`') {
                    my ($j, $inner) = ($i + 1, '');
                    while ($j < $n && $chars[$j] ne '`') { $inner .= $chars[ $j++ ] }
                    parse($inner, $depth + 1);
                    $word .= '`...`';
                    $i = $j + 1;
                    next;
                }
                $word .= $chars[ $i++ ];
            }
            $i++;
            next;
        }
        if ($c eq '\\') {
            if ($i + 1 < $n) { $inword = 1; $word .= $chars[ $i + 1 ] }
            $i += 2;
            next;
        }
        if ($c eq '$' && $i + 1 < $n && $chars[ $i + 1 ] eq '(') {
            my $arith = ($i + 2 < $n && $chars[ $i + 2 ] eq '(');
            my ($inner, $next) = grab_paren(\@chars, $i + 2);
            parse($inner, $depth + 1) unless $arith;
            $inword = 1;
            $word .= $arith ? '$((...))' : '$(...)';
            $i = $next;
            next;
        }
        if ($c eq '`') {
            my ($j, $inner) = ($i + 1, '');
            while ($j < $n && $chars[$j] ne '`') { $inner .= $chars[ $j++ ] }
            parse($inner, $depth + 1);
            $inword = 1;
            $word .= '`...`';
            $i = $j + 1;
            next;
        }
        if ($c =~ /[ \t\r]/) { $flush_word->(); $i++; next }
        if ($c eq "\n" || $c eq ';') { $flush_seg->(0); $i++; next }
        if ($c eq '#' && !$inword) {
            $i++ while $i < $n && $chars[$i] ne "\n";
            next;
        }
        if ($c eq '&') {
            my $prev = $i > 0       ? $chars[ $i - 1 ] : '';
            my $next = $i + 1 < $n ? $chars[ $i + 1 ] : '';
            if ($next eq '&') { $flush_seg->(0); $i += 2; next }
            if ($prev eq '>' || $prev eq '<' || $next eq '>') { $inword = 1; $word .= '&'; $i++; next }
            $flush_seg->(1);
            $i++;
            next;
        }
        if ($c eq '|') { $flush_seg->(0); $i += ($i + 1 < $n && $chars[ $i + 1 ] eq '|') ? 2 : 1; next }
        if ($c eq '(' || $c eq ')') { $flush_seg->(0); $i++; next }
        $inword = 1;
        $word .= $c;
        $i++;
    }
    $flush_seg->(0);
}

parse($cmd, 0);
print JSON::PP->new->utf8->canonical->encode({ segments => \@segments, heredocs => \@heredocs }), "\n";
