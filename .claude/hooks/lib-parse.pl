#!/usr/bin/perl
# Parse a shell command line (stdin) into segments. Print one JSON object on stdout:
#   { "error": "" or a text,
#     "segments": [ { "argv": [...], "env": [...], "bg": bool, "cwd": "dir or empty",
#                     "redirects": [write targets], "inputs": [read sources], "dev": bool, "git": {...} } ],
#     "heredocs": [ "body", ... ] }
# It cuts the heredoc bodies, removes quotes, splits at ; & | && || ( ) { } and newlines, looks into $(...), backticks,
# "bash -c", "eval", "xargs", "find -exec", here-strings, and heredocs that a shell reads, and drops the prefixes
# env, nohup, timeout, sudo, VAR=1, and a path before the program.
# A word inside a quoted string or a heredoc is data, never a command.
# A command that cannot be read (unbalanced quote, nesting deeper than 8) gives "error". The hooks block it.
use strict;
use warnings;
use JSON::PP;

binmode(STDIN, ':utf8');
my $cmd = do { local $/; <STDIN> };
$cmd = '' unless defined $cmd;
my (@heredocs, @herestrings, @segments);
my $error = '';
my $cwd   = '';
my $list_start = 0;
my $MAX_DEPTH = 8;

$cmd =~ s/\\\n//g;    # a line continuation joins the lines

# ---------- 1. Cut the heredoc bodies. Only a "<<" outside quotes, comments, and $(( )) counts. ----------
sub cut_heredocs {
    my ($s) = @_;
    my @c = split //, $s;
    my ($n, $i, $out) = (scalar @c, 0, '');
    my ($sq, $dq, $arith) = (0, 0, 0);
    my @pending;
    my $at_word_start = 1;
    while ($i < $n) {
        my $ch = $c[$i];
        if ($sq) { $out .= $ch; $sq = 0 if $ch eq "'"; $i++; next }
        if ($dq) {
            if ($ch eq '\\' && $i + 1 < $n) { $out .= $ch . $c[ $i + 1 ]; $i += 2; next }
            $dq = 0 if $ch eq '"';
            $out .= $ch; $i++; next;
        }
        if ($ch eq '\\' && $i + 1 < $n) { $out .= $ch . $c[ $i + 1 ]; $i += 2; $at_word_start = 0; next }
        if ($ch eq "'") { $sq = 1; $out .= $ch; $i++; $at_word_start = 0; next }
        if ($ch eq '"') { $dq = 1; $out .= $ch; $i++; $at_word_start = 0; next }
        if ($ch eq '$' && $i + 2 < $n && $c[ $i + 1 ] eq '(' && $c[ $i + 2 ] eq '(') { $arith++; $out .= '$(('; $i += 3; next }
        if ($arith && $ch eq ')' && $i + 1 < $n && $c[ $i + 1 ] eq ')') { $arith--; $out .= '))'; $i += 2; next }
        if ($ch eq '#' && $at_word_start && !$arith) {
            while ($i < $n && $c[$i] ne "\n") { $out .= $c[ $i++ ] }
            next;
        }
        if ($ch eq '<' && !$arith && $i + 1 < $n && $c[ $i + 1 ] eq '<' && ($i == 0 || $c[ $i - 1 ] ne '<') && ($i + 2 >= $n || $c[ $i + 2 ] ne '<')) {
            my $j = $i + 2;
            my $dash = 0;
            if ($j < $n && $c[$j] eq '-') { $dash = 1; $j++ }
            $j++ while $j < $n && $c[$j] =~ /[ \t]/;
            my ($delim, $quoted) = ('', 0);
            while ($j < $n && $c[$j] !~ /[\s;&|()<>]/) {
                if ($c[$j] eq "'" || $c[$j] eq '"') {
                    my $q = $c[ $j++ ]; $quoted = 1;
                    while ($j < $n && $c[$j] ne $q) { $delim .= $c[ $j++ ] }
                    $j++;
                    next;
                }
                if ($c[$j] eq '\\') { $quoted = 1; $j++; next }
                $delim .= $c[ $j++ ];
            }
            if (length $delim) { push @pending, [ $delim, $dash, $quoted ]; $i = $j; $at_word_start = 0; next }
        }
        if ($ch eq "\n") {
            $out .= $ch; $i++;
            for my $p (@pending) {
                my ($delim, $dash, $quoted) = @$p;
                my @body;
                while ($i < $n) {
                    my $line = '';
                    $line .= $c[ $i++ ] while $i < $n && $c[$i] ne "\n";
                    $i++;
                    my $t = $line;
                    $t =~ s/^\t+// if $dash;
                    last if $t eq $delim;
                    push @body, $line;
                }
                push @heredocs, [ join("\n", @body), $quoted ];
            }
            @pending = ();
            $at_word_start = 1;
            next;
        }
        $at_word_start = ($ch =~ /[ \t;&|(]/) ? 1 : 0;
        $out .= $ch; $i++;
    }
    for my $p (@pending) { push @heredocs, [ '', $p->[2] ] }
    return $out;
}

sub decode_ansi_c {    # the text between $' and ', escapes decoded
    my ($t) = @_;
    $t =~ s/\\x([0-9a-fA-F]{1,2})/chr(hex($1))/ge;
    $t =~ s/\\([0-7]{1,3})/chr(oct($1))/ge;
    $t =~ s/\\n/\n/g; $t =~ s/\\t/\t/g; $t =~ s/\\r/\r/g;
    $t =~ s/\\(['"\\])/$1/g;
    return $t;
}

# grab_paren(\@chars, $start): the text up to the matching ")" and the index after it. It knows quotes and "case".
sub grab_paren {
    my ($chars, $i) = @_;
    my ($depth, $casedepth, $inner, $word) = (1, 0, '', '');
    my $n = scalar @$chars;
    while ($i < $n) {
        my $c = $chars->[$i];
        if ($c eq "'") {
            $inner .= $c; $i++;
            while ($i < $n && $chars->[$i] ne "'") { $inner .= $chars->[ $i++ ] }
            $inner .= "'" if $i < $n; $i++; $word = ''; next;
        }
        if ($c eq '"') {
            $inner .= $c; $i++;
            while ($i < $n && $chars->[$i] ne '"') {
                if ($chars->[$i] eq '\\' && $i + 1 < $n) { $inner .= $chars->[$i] . $chars->[ $i + 1 ]; $i += 2; next }
                $inner .= $chars->[ $i++ ];
            }
            $inner .= '"' if $i < $n; $i++; $word = ''; next;
        }
        if ($c eq '\\' && $i + 1 < $n) { $inner .= $c . $chars->[ $i + 1 ]; $i += 2; next }
        if ($c =~ /[\s;&|()]/) {
            $casedepth++ if $word eq 'case';
            $casedepth-- if $word eq 'esac' && $casedepth > 0;
            $word = '';
        } else { $word .= $c }
        if ($c eq '(') { $depth++ }
        elsif ($c eq ')') {
            if ($casedepth > 0 && $depth == 1) { $inner .= $c; $i++; next }
            $depth--;
            last if $depth == 0;
        }
        $inner .= $c;
        $i++;
    }
    $error ||= 'unbalanced parenthesis' if $depth != 0;
    return ($inner, $i + 1);
}

my %SHELL = map { $_ => 1 } qw(bash sh zsh dash ksh);

sub is_dev {    # is this program a server or a watcher that never ends?
    my @a   = @_;
    my $cmd = shift @a;
    return 0 unless defined $cmd;
    my $all = join(' ', @a);
    return 0 if $all =~ /(^|\s)(--help|-h|--version|-V)(\s|$)/ && $cmd ne 'tail';
    my %runner = map { $_ => 1 } qw(pnpm npm yarn bun pnpx bunx npx);
    my %optarg = map { $_ => 1 } qw(--filter -F --dir -C --prefix --workspace --cwd --registry --loglevel --workspace-concurrency --reporter --config);
    $optarg{'-w'} = 1 if $cmd eq 'npm';
    my $script_dev = sub { my $s = shift; return ($s =~ /^(dev|start|serve|preview|watch)(:|$)/ || $s =~ /:watch$/) ? 1 : 0 };
    if ($runner{$cmd}) {
        my @rest  = @a;
        my $watch = ($all =~ /(^|\s)(--watch|--watch=true)(\s|$)/) ? 1 : 0;
        while (@rest) {
            if ($optarg{ $rest[0] }) { shift @rest; shift @rest; next }
            if ($rest[0] =~ /^-/) { shift @rest; next }
            last;
        }
        return 0 unless @rest;
        my $first = shift @rest;
        if ($first =~ /^(run|run-script|exec|dlx|x)$/) {
            while (@rest) {
                if ($optarg{ $rest[0] }) { shift @rest; shift @rest; next }
                if ($rest[0] =~ /^-/) { shift @rest; next }
                last;
            }
            return 0 unless @rest;
            $first = shift @rest;
        }
        return 1 if $script_dev->($first);
        return 1 if $watch && $first =~ /^(test|build|check|lint|test:[a-z]+)$/;
        return is_dev($first, @rest) if $first =~ /^(vite|svelte-kit|tauri|vitest|playwright|stripe|docker|docker-compose|tsc|svelte-check|drizzle-kit)$/;
        return 0;
    }
    return 1 if $all =~ /(^|\s)--watch(=true)?(\s|$)/ && $cmd =~ /^(node|tsc|svelte-check|vite|vitest|tsx|nodemon)$/;
    return 1 if $cmd =~ /^(tsc|svelte-check)$/ && $all =~ /(^|\s)-w(\s|$)/;
    return 1 if $cmd eq 'nodemon';
    return 1 if $cmd eq 'tail' && $all =~ /(^|\s)-[a-zA-Z]*[fF]/;
    return 1 if $cmd eq 'cargo' && (($a[0] // '') eq 'watch' || ((($a[0] // '') eq 'tauri') && (($a[1] // '') eq 'dev')));
    return 1 if $cmd eq 'drizzle-kit' && ($a[0] // '') eq 'studio';
    if ($cmd eq 'vite')       { return (($a[0] // '') =~ /^(build|optimize)$/) ? 0 : 1 }
    if ($cmd eq 'svelte-kit') { return (($a[0] // '') =~ /^(dev|preview)$/) ? 1 : 0 }
    if ($cmd eq 'tauri')      { return (($a[0] // '') eq 'dev') ? 1 : 0 }
    if ($cmd eq 'vitest')     { return ($all =~ /(^|\s)(run|--run|--watch=false|bench|list)(\s|$)/) ? 0 : 1 }
    if ($cmd eq 'playwright') { return ((($a[0] // '') =~ /^(show-report|codegen)$/) || $all =~ /(^|\s)--ui(-port=\d+)?(\s|$)/) ? 1 : 0 }
    if ($cmd eq 'stripe')     { return ((($a[0] // '') eq 'listen') && $all !~ /--print-secret/) ? 1 : 0 }
    if ($cmd eq 'docker' || $cmd eq 'docker-compose') {
        my @r = @a;
        if ($cmd eq 'docker') {
            return 1 if ($r[0] // '') eq 'logs' && $all =~ /(^|\s)-[a-zA-Z]*f/;
            return 0 unless ($r[0] // '') eq 'compose';
            shift @r;
        }
        while (@r && $r[0] =~ /^-/) { my $o = shift @r; shift @r if $o =~ /^(-f|-p|--file|--project-name|--profile|--env-file)$/ }
        return 0 unless @r && $r[0] eq 'up';
        return ($all =~ /(^|\s)(-d|--detach|--wait|--no-start)(\s|$)/) ? 0 : 1;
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
    my ($short, $fvalue) = ('', '');
    my (@long, @msgs, @trailers, @paths);
    my $after_dd = 0;
    for (my $k = 0; $k < @args; $k++) {
        my $t = $args[$k];
        if ($after_dd) { push @paths, $t; next }
        if ($t eq '--') { $after_dd = 1; next }
        if ($t =~ /^--message(?:=(.*))?$/s) { push @msgs, defined $1 ? $1 : ($args[ ++$k ] // ''); push @long, '--message'; next }
        if ($t =~ /^--file(?:=(.*))?$/s)    { $fvalue = defined $1 ? $1 : ($args[ ++$k ] // ''); push @long, '--file'; next }
        if ($t =~ /^--trailer(?:=(.*))?$/s) { push @trailers, defined $1 ? $1 : ($args[ ++$k ] // ''); push @long, '--trailer'; next }
        if ($t =~ /^--(reuse-message|reedit-message|fixup|squash|author|date|cleanup|template)(=.*)?$/) { $k++ unless defined $2; push @long, "--$1"; next }
        if ($t =~ /^--/) { push @long, $t; next }
        if ($t =~ /^-[A-Za-z]/) {
            my @cs = split //, substr($t, 1);
            for (my $c = 0; $c < @cs; $c++) {
                my $ch   = $cs[$c];
                my $rest = $c < $#cs ? join('', @cs[ $c + 1 .. $#cs ]) : '';
                if ($ch eq 'm') { push @msgs, length($rest) ? $rest : ($args[ ++$k ] // ''); $short .= 'm'; last }
                if ($ch =~ /^[FCct]$/) {
                    my $v = length($rest) ? $rest : ($args[ ++$k ] // '');
                    $fvalue = $v if $ch eq 'F';
                    $short .= $ch;
                    last;
                }
                if ($ch =~ /^[Su]$/) { $short .= $ch; last }
                $short .= $ch;
            }
            next;
        }
        push @paths, $t;
    }
    return { global => \@global, sub => $sub, args => \@args, short => $short, long => \@long, msgs => \@msgs, trailers => \@trailers, fvalue => $fvalue, paths => \@paths };
}

sub join_path { my ($base, $p) = @_; return $p if $p =~ m{^/} || $base eq ''; return "$base/$p" }

sub add_segment {
    my ($words, $bg, $depth) = @_;
    my @a = @$words;
    my @env;
    my $seg_cwd = $cwd;
    my $changed = 1;
    while (@a && $changed) {
        $changed = 0;
        if ($a[0] =~ /^[A-Za-z_][A-Za-z0-9_]*=/) { push @env, shift @a; $changed = 1; next }
        (my $base = $a[0]) =~ s{.*/}{};
        return if $base eq 'command' && @a > 1 && $a[1] =~ /^-[vV]/;    # a lookup, not a run
        if ($base =~ /^(env|nohup|command|exec|time|sudo|nice|then|do|else|elif|if|while|until|!|builtin|stdbuf|setsid)$/) {
            shift @a;
            while (@a && $a[0] =~ /^-/) {
                my $o = shift @a;
                if ($base eq 'env' && $o =~ /^(-C|--chdir)$/) { $seg_cwd = join_path($seg_cwd, shift(@a) // ''); next }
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
    my (@argv, @redirects, @inputs);
    for (my $k = 0; $k < @a; $k++) {
        my $t = $a[$k];
        if ($t =~ /^<<<(.*)$/s) { my $v = length($1) ? $1 : ($a[ ++$k ] // ''); push @herestrings, $v; next }
        next if $t =~ /^[0-9]*[<>]&[0-9-]*$/;
        if ($t =~ /^(?:[0-9]*>>?\|?|&>>?|>\|)(.*)$/s && $t =~ /^(?:[0-9]*>|&>)/) { my $v = length($1) ? $1 : ($a[ ++$k ] // ''); push @redirects, $v; next }
        if ($t =~ /^[0-9]*<(.*)$/s) { my $v = length($1) ? $1 : ($a[ ++$k ] // ''); push @inputs, $v; next }
        push @argv, $t;
    }
    my $bgv = $bg ? JSON::PP::true : JSON::PP::false;
    if (!@argv) {
        return unless @redirects || @env;
        push @segments, { argv => [], env => \@env, bg => $bgv, cwd => $seg_cwd, redirects => \@redirects, inputs => \@inputs, dev => JSON::PP::false };
        return;
    }
    $argv[0] =~ s{.*/}{};
    if ($argv[0] eq 'cd') { $cwd = (@argv > 1 && $argv[1] ne '-') ? join_path($cwd, $argv[1]) : '?' }
    my %seg = (argv => \@argv, env => \@env, bg => $bgv, cwd => $seg_cwd, redirects => \@redirects, inputs => \@inputs);
    $seg{dev} = is_dev(@argv) ? JSON::PP::true : JSON::PP::false;
    $seg{git} = git_info(@argv[ 1 .. $#argv ]) if $argv[0] eq 'git';
    push @segments, \%seg;
    if ($SHELL{ $argv[0] }) {
        my $has_c = 0;
        for (my $k = 1; $k < @argv; $k++) {
            next unless $argv[$k] =~ /^-[A-Za-z]*c[A-Za-z]*$/;
            my $j = $k + 1;
            $j++ while $j < @argv && $argv[$j] =~ /^-/;
            parse($argv[$j], $depth + 1) if defined $argv[$j];
            $has_c = 1;
            last;
        }
        my @operands = grep { $_ !~ /^-/ } @argv[ 1 .. $#argv ];    # a script file means: stdin is not the program
        $seg{reads_stdin} = 1 if !$has_c && (!@operands || grep { $_ eq '-s' || $_ eq '-' } @argv[ 1 .. $#argv ]);
    }
    elsif ($argv[0] eq 'eval' && @argv > 1) { parse(join(' ', @argv[ 1 .. $#argv ]), $depth + 1) }
    elsif ($argv[0] eq 'xargs') {
        my @rest = @argv[ 1 .. $#argv ];
        shift @rest while @rest && $rest[0] =~ /^-/;
        add_segment(\@rest, $bg, $depth + 1) if @rest;
    }
    elsif ($argv[0] eq 'find') {
        for (my $k = 1; $k < @argv; $k++) {
            next unless $argv[$k] =~ /^-(exec|execdir|ok|okdir)$/;
            my @sub;
            for (my $j = $k + 1; $j < @argv; $j++) { last if $argv[$j] eq ';' || $argv[$j] eq '+'; push @sub, $argv[$j] }
            add_segment(\@sub, $bg, $depth + 1) if @sub;
        }
    }
}

sub parse {
    my ($s, $depth) = @_;
    if ($depth > $MAX_DEPTH) { $error ||= 'nesting is too deep'; return }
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
    my $sub = sub { my ($t) = @_; parse($t, $depth + 1) };
    my $backtick = sub {
        my ($j, $inner) = ($_[0] + 1, '');
        while ($j < $n && $chars[$j] ne '`') {
            if ($chars[$j] eq '\\' && $j + 1 < $n && $chars[ $j + 1 ] eq '`') { $inner .= '`'; $j += 2; next }
            $inner .= $chars[ $j++ ];
        }
        $error ||= 'unbalanced backtick' if $j >= $n;
        $sub->($inner);
        return $j + 1;
    };
    while ($i < $n) {
        my $c = $chars[$i];
        if ($c eq "'") {
            $inword = 1;
            $i++;
            while ($i < $n && $chars[$i] ne "'") { $word .= $chars[ $i++ ] }
            $error ||= 'unbalanced quote' if $i >= $n;
            $i++;
            next;
        }
        if ($c eq '$' && $i + 1 < $n && $chars[ $i + 1 ] eq "'") {
            $inword = 1;
            $i += 2;
            my $t = '';
            while ($i < $n && $chars[$i] ne "'") {
                if ($chars[$i] eq '\\' && $i + 1 < $n) { $t .= $chars[ $i++ ] }
                $t .= $chars[ $i++ ];
            }
            $error ||= 'unbalanced quote' if $i >= $n;
            $i++;
            $word .= decode_ansi_c($t);
            next;
        }
        if ($c eq '"' || ($c eq '$' && $i + 1 < $n && $chars[ $i + 1 ] eq '"')) {
            $i++ if $c eq '$';
            $inword = 1;
            $i++;
            my $closed = 0;
            while ($i < $n) {
                if ($chars[$i] eq '"') { $closed = 1; last }
                if ($chars[$i] eq '\\' && $i + 1 < $n) { $word .= $chars[ $i + 1 ]; $i += 2; next }
                if ($chars[$i] eq '$' && $i + 1 < $n && $chars[ $i + 1 ] eq '(') {
                    my ($inner, $next) = grab_paren(\@chars, $i + 2);
                    $sub->($inner);
                    $word .= '$(...)';
                    $i = $next;
                    next;
                }
                if ($chars[$i] eq '`') { $i = $backtick->($i); $word .= '`...`'; next }
                $word .= $chars[ $i++ ];
            }
            $error ||= 'unbalanced quote' unless $closed;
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
            $sub->($inner) unless $arith;
            $inword = 1;
            $word .= $arith ? '$((...))' : '$(...)';
            $i = $next;
            next;
        }
        if ($c eq '`') { $i = $backtick->($i); $inword = 1; $word .= '`...`'; next }
        if ($c eq '<' && $i + 1 < $n && $chars[ $i + 1 ] eq '(') {    # process substitution: its text is a command
            my ($inner, $next) = grab_paren(\@chars, $i + 2);
            $sub->($inner);
            $inword = 1; $word .= '<(...)';
            $i = $next;
            next;
        }
        if ($c =~ /[ \t\r]/) { $flush_word->(); $i++; next }
        if ($c eq "\n" || $c eq ';') { $flush_seg->(0); $list_start = @segments; $i++; next }
        if ($c eq '#' && !$inword) {
            $i++ while $i < $n && $chars[$i] ne "\n";
            next;
        }
        if ($c eq '&') {
            my $prev = $i > 0      ? $chars[ $i - 1 ] : '';
            my $next = $i + 1 < $n ? $chars[ $i + 1 ] : '';
            if ($next eq '&') { $flush_seg->(0); $i += 2; next }
            if ($prev eq '>' || $prev eq '<' || $next eq '>') { $inword = 1; $word .= '&'; $i++; next }
            $flush_seg->(1);
            $_->{bg} = JSON::PP::true for @segments[ $list_start .. $#segments ];
            $list_start = @segments;
            $i++;
            next;
        }
        if ($c eq '|') {
            if ($i > 0 && $chars[ $i - 1 ] eq '>') { $inword = 1; $word .= '|'; $i++; next }    # ">|" is a redirect
            $flush_seg->(0);
            $i += ($i + 1 < $n && $chars[ $i + 1 ] eq '|') ? 2 : 1;
            next;
        }
        if ($c eq '(' || $c eq ')' || ($c eq '}' && !$inword)) { $flush_seg->(0); $i++; next }
        if ($c eq '{' && !$inword && ($i + 1 >= $n || $chars[ $i + 1 ] =~ /\s/)) { $i++; next }    # a brace group
        $inword = 1;
        $word .= $c;
        $i++;
    }
    $flush_seg->(0);
}

my $text = cut_heredocs($cmd);
parse($text, 0);

# A shell that reads its program from stdin: the here-strings, the heredocs, and the words of echo and printf are code.
if (grep { $_->{reads_stdin} } @segments) {
    my @code = (@herestrings, map { $_->[0] } @heredocs);
    for my $s (@segments) {
        next unless @{ $s->{argv} } && $s->{argv}[0] =~ /^(echo|printf|cat)$/;
        push @code, join(' ', @{ $s->{argv} }[ 1 .. $#{ $s->{argv} } ]);
    }
    parse($_, 1) for @code;
}
# A heredoc without a quoted delimiter runs $(...) and backticks.
for my $h (@heredocs) {
    next if $h->[1];
    my $body = $h->[0];
    parse($1, 1) while $body =~ /\$\(([^()]*)\)/g;
    parse($1, 1) while $body =~ /`([^`]*)`/g;
}
# "wait" after a background server blocks as long as the server runs.
for my $k (1 .. $#segments) {
    next unless ($segments[$k]{argv}[0] // '') eq 'wait';
    next unless grep { $_->{dev} && $_->{bg} } @segments[ 0 .. $k - 1 ];
    $segments[$k]{dev} = JSON::PP::true;
    $segments[$k]{bg}  = JSON::PP::false;
}
delete $_->{reads_stdin} for @segments;
print JSON::PP->new->utf8->canonical->encode({ error => $error, segments => \@segments, heredocs => [ map { $_->[0] } @heredocs ] }), "\n";
