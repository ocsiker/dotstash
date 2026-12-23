#!/usr/bin/perl
# Chép file và tách token. Được gọi bởi dotstash.sh; chỉ dùng perl có sẵn (perl-base).
#   loc-token.pl gom  FILE_GIATRI            < danh sách file mã hoá (ngăn bởi \0)
#   loc-token.pl chep FILE_GIATRI FILE_MA FILE_BAOCAO FILE_CHUYEN < cặp nguồn\0đích\0
#   loc-token.pl soat FILE_GIATRI            < danh sách file đã lưu (ngăn bởi \0)
#   loc-token.pl doiten HOME_CU HOME_MOI     < một file cấu hình hệ thống, in ra bản đã đổi
#   loc-token.pl ghep FILE_MA xem|ghi THU_MUC_CAT THU_MUC_BIMAT BAOCAO < bộ ba nguồn\0đích\0quyền\0
# Không bao giờ in giá trị token; báo cáo chỉ có đường dẫn, số dòng và tên biến.
use strict; use warnings;
$/ = "\0"; $| = 1;
my $mode = shift @ARGV;

my $TOK = qr/(?<![A-Za-z0-9])(?:sk-[A-Za-z0-9_-]{16,}|[sr]k_live_[A-Za-z0-9]{16,}|gsk_[A-Za-z0-9]{20,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|glpat-[A-Za-z0-9_-]{16,}|xox[abeprs]-[A-Za-z0-9-]{10,}|AKIA[A-Z0-9]{16}|AIza[A-Za-z0-9_-]{30,}|hf_[A-Za-z0-9]{20,}|npm_[A-Za-z0-9]{20,}|tskey-[A-Za-z0-9-]{10,}|eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_.-]+)/;
my $WORD = qr/(?:pass(?:word|wd|phrase)|(?<![A-Za-z])(?:pass|pwd|pw)(?![A-Za-z])|secret|token|api[_-]?key|access[_-]?key|private[_-]?key|credential)/i;
my $MARK = qr/\@\@DOTSTASH_\d+\@\@/;

sub slurp { my $f = shift; open(my $h, '<:raw', $f) or return; local $/; my $d = <$h>; close $h; defined $d ? $d : '' }
sub is_text { index(substr($_[0], 0, 65536), "\0") < 0 }

# Trả về danh sách [vị trí, độ dài] của các giá trị bí mật trong một file text
sub find_secrets {
  my ($d, $path) = @_; my @hit;
  my $add = sub { my ($s, $e) = @_; my $v = substr($$d, $s, $e - $s);
    return if $v =~ /^$MARK$/ || $v =~ /^\$/ || $v =~ /^\*+$/ || $v =~ /^[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)+$/ || $v =~ /^(?:true|false|null|none|required|optional)$/i;
    push @hit, [$s, $e - $s] };
  while ($$d =~ /$TOK/g) { $add->($-[0], $+[0]) }
  while ($$d =~ m{://[^/:@\s"'\$]{1,100}:([^/@\s"'\$]{1,300})@}g) { $add->($-[1], $+[1]) }
  while ($$d =~ /authorization["']?\s*[:=]\s*["']?(?:bearer|basic|token)\s+([A-Za-z0-9._~+\/=-]{8,})/ig) { $add->($-[1], $+[1]) }
  while ($$d =~ /\b(?:sshpass[ \t]+-p[ \t]*|mysql(?:dump)?\b[^\n]{0,300}?[ \t]-p|curl\b[^\n]{0,300}?[ \t](?:-u|--user)[ \t]+["']?[^\s:"'\$]+:)["']?([^\s"'\$-][^\s"']{3,})/g) { $add->($-[1], $+[1]) }
  while ($$d =~ m{\b(?:sql|sqlplus|conn|connect)\b[^\n]{0,300}?[ \t"'][A-Za-z0-9_]{1,60}/([^/@\s"'\$]+)@}ig) { $add->($-[1], $+[1]) }
  # tên = "giá trị" ; giá trị không có dấu nháy chỉ tính trong file không phải mã nguồn
  my $code = $path =~ /\.(?:lua|py|js|ts|cjs|json|rasi|vim|pl|c|h|java)$/;
  while ($$d =~ /$WORD[\w.-]{0,60}["'\]]*[ \t]*(?::|=>?)[ \t]*(?:"([^"\n]{6,})"|'([^'\n]{6,})'|([^\s"'\$<>(){}\[\],;`]{6,})(?=[\s;,]|\z))/g) {
    if (defined $1) { $add->($-[1], $+[1]) } elsif (defined $2) { $add->($-[2], $+[2]) }
    elsif (!$code) { $add->($-[3], $+[3]) }
  }
  @hit = sort { $a->[0] <=> $b->[0] || $b->[1] <=> $a->[1] } @hit;
  my (@out, $end); $end = -1;
  for (@hit) { next if $_->[0] < $end; push @out, $_; $end = $_->[0] + $_->[1] }
  return @out;
}
sub line_no { my ($d, $pos) = @_; my $s = substr($$d, 0, $pos); 1 + ($s =~ tr/\n//) }
sub var_name { my ($d, $pos) = @_; my $s = substr($$d, 0, $pos); $s =~ s/.*\n//s;
  return $s =~ /([A-Za-z_][A-Za-z0-9_.-]{0,40})["'\]]*\s*(?::|=>?)\s*["']?$/ && $1 !~ /\d.*\d.*\d.*\d/ ? $1 : '-' }
sub load_vals { my $f = shift; my %v; my $d = slurp($f); $d = '' unless defined $d; $v{pack('H*', $_)} = 1 for grep { length } split /\n/, $d; \%v }
sub save_vals { my ($f, $v) = @_; open(my $h, '>', $f) or die "không ghi được $f\n"; print $h unpack('H*', $_), "\n" for sort keys %$v; close $h or die "không ghi được $f\n" }
# Chỉ tìm lại nguyên văn các giá trị đủ dài, tránh trùng với từ thông thường
sub literal_re { my $v = shift; my @l = sort { length $b <=> length $a } grep { length >= 10 } keys %$v; @l ? join('|', map quotemeta, @l) : undef }

# Đổi /home/<user cũ> thành home mới. Không đụng /home/<user cũ>2 hay /mnt/home/<user cũ>
sub doi_home { my ($d, $old, $new) = @_; my $n = 0;
  $$d =~ s{(/[\w.-]+)?\Q$old\E(?![\w-]|\.\w)}{defined $1 ? $& : do { $n++; $new }}ge; $n }
# Giá trị token giữ nguyên văn, trừ khi chính nó là một đường dẫn trong home cũ
sub doi_gt { my ($v, $old, $new) = @_; doi_home(\$v, $old, $new) if $old ne '' && $v =~ m{^\Q$old\E(?:/|$)}; $v }
# File trong phần mã hoá: đổi đường dẫn nhưng chừa các chuỗi giống token
sub doi_home_chua { my ($d, $old, $new) = @_; my ($o, $p, $n) = ('', 0, 0);
  for (find_secrets($d, ''), [length $$d, 0]) { my $x = substr($$d, $p, $_->[0] - $p); $n += doi_home(\$x, $old, $new);
    my $v = substr($$d, $_->[0], $_->[1]); my $w = doi_gt($v, $old, $new); $n++ if $w ne $v; $o .= $x . $w; $p = $_->[0] + $_->[1] }
  $$d = $o; $n }

if ($mode eq 'gom') {
  my ($vf) = @ARGV; my $v = load_vals($vf);
  while (my $f = <STDIN>) { chomp $f; next if ! -f $f || -s $f > 5_000_000; my $d = slurp($f); next unless defined $d && is_text($d);
    $v->{substr($d, $_->[0], $_->[1])} = 1 for find_secrets(\$d, $f) }
  save_vals($vf, $v);
}
elsif ($mode eq 'chep') {
  my ($vf, $mf, $rf, $sf) = @ARGV; my $v = load_vals($vf); my (@pair, %id, $n);
  while (defined(my $s = <STDIN>)) { my $t = <STDIN>; chomp $s; chomp $t; push @pair, [$s, $t] }
  # Lượt 1: gom giá trị từ mọi file thường, để token ở file này cũng bị che ở file khác
  for (@pair) { my $s = $_->[0]; next if -l $s || ! -f $s || -s $s > 5_000_000; my $d = slurp($s); next unless defined $d && is_text($d);
    $v->{substr($d, $_->[0], $_->[1])} = 1 for find_secrets(\$d, $s) }
  save_vals($vf, $v);
  my $lit = literal_re($v); $lit = qr/$lit/ if defined $lit;
  open(my $M, '>', $mf) or die; open(my $R, '>', $rf) or die; open(my $S, '>', $sf) or die;
  for (@pair) {
    my ($s, $t) = @$_;
    if (-l $s) { symlink(readlink($s), $t) or warn "  CẢNH BÁO không chép được symlink $s: $!\n"; next }
    my $d = slurp($s); if (!defined $d) { warn "  CẢNH BÁO không đọc được $s: $!\n"; print $R "LOI\t$s\t-\t-\n"; next }
    my $text = is_text($d);
    if ($text && $d =~ /$MARK/) { print $R "DANHDAU\t$s\t-\t-\n"; next }
    if ($d =~ /-----BEGIN [A-Z ]*PRIVATE KEY-----\s+[A-Za-z0-9+\/=]{20}/ || (!$text && ($d =~ /$TOK/ && $s !~ /\.(?:ttf|otf|ttc|png|jpe?g|gif|webp)$/i || defined $lit && $d =~ $lit))) {
      print $S "$s\0"; print $R "CHUYEN\t$s\t-\t-\n"; next }
    if ($text) {
      my @h = find_secrets(\$d, $s);
      if (defined $lit) { while ($d =~ /$lit/g) { push @h, [$-[0], $+[0] - $-[0]] }
        @h = sort { $a->[0] <=> $b->[0] || $b->[1] <=> $a->[1] } @h; my $e = -1; @h = grep { $_->[0] >= $e ? ($e = $_->[0] + $_->[1], 1)[1] : 0 } @h }
      my ($o, $p) = ('', 0);
      for (@h) { my $val = substr($d, $_->[0], $_->[1]);
        if (!$id{$val}) { $id{$val} = ++$n; print $M "$n\t", unpack('H*', $val), "\n" }
        print $R "TACH\t$s\t", line_no(\$d, $_->[0]), "\t", var_name(\$d, $_->[0]), "\n";
        $o .= substr($d, $p, $_->[0] - $p) . "\@\@DOTSTASH_$id{$val}\@\@"; $p = $_->[0] + $_->[1] }
      $d = $o . substr($d, $p);
    }
    my @st = stat $s;
    open(my $h, '>:raw', $t) or do { warn "  CẢNH BÁO không ghi được $t: $!\n"; print $R "LOI\t$s\t-\t-\n"; next };
    print $h $d or die "Lỗi ghi $t: $!\n"; close $h or die "Lỗi ghi $t: $!\n";
    chmod(($st[2] & 0777) | 0600, $t); utime $st[8], $st[9], $t;
  }
  close $M or die; close $R or die; close $S or die;
}
elsif ($mode eq 'soat') {
  # Soát lại độc lập trên file đã lưu, gồm cả file nhị phân
  my ($vf) = @ARGV; my $lit = literal_re(load_vals($vf)); $lit = qr/$lit/ if defined $lit; my $bad = 0;
  while (my $f = <STDIN>) { chomp $f; my $d;
    if (-l $f) { $d = readlink $f } else { $d = slurp($f) }
    if (!defined $d) { print "$f: không đọc lại được\n"; $bad = 1; next }
    my $font = $f =~ /\.(?:ttf|otf|ttc|png|jpe?g|gif|webp)$/i;
    my @h = is_text($d) ? find_secrets(\$d, $f) : ();
    if (@h) { print "$f: dòng ", line_no(\$d, $h[0][0]), "\n"; $bad = 1 }
    elsif (defined $lit && "$f\n$d" =~ $lit || !$font && $d =~ /$TOK/ || $f =~ /$TOK/) { print "$f: có chuỗi trùng với một token\n"; $bad = 1 }
  }
  exit($bad ? 3 : 0);
}
elsif ($mode eq 'ghep') {
  # Đặt file từ backup về chỗ cũ: điền lại token, cất file đang có, rồi mới ghi
  my ($mf, $do, $keep, $sec, $rf) = @ARGV; my $H = $ENV{HOME}; $H =~ s{/+$}{}; $do = $do eq 'ghi';
  my $OH = $ENV{DOTSTASH_HOME_CU} // '';
  my %m; for (split /\n/, slurp($mf) // '') { my ($n, $x) = split /\t/; $m{$n} = pack('H*', $x) }
  open(my $R, '>', $rf) or die "không ghi được báo cáo\n";
  my $stash = sub { my $p = shift; my $rel = substr($p, length($H) + 1); my $to = "$keep/$rel"; my $d = '';
    for (split m{/}, $to =~ s{/[^/]*$}{}r) { next if $_ eq ''; $d .= "/$_"; mkdir $d, 0700 unless -d $d }
    return 1 if rename $p, $to; return system('cp', '-a', '--', $p, $to) == 0 && system('rm', '-rf', '--', $p) == 0 };
  while (defined(my $s = <STDIN>)) { my $t = <STDIN>; my $perm = <STDIN>; chomp($s, $t, $perm);
    if (index($t, "$H/") != 0 || $t =~ m{/\.\.(?:/|$)}) { print $R "LOI\t$t\n"; next }
    my ($link, $d); my $dh = 0;
    if (-l $s) { $link = readlink $s }
    else { $d = slurp($s); if (!defined $d) { print $R "LOI\t$t\n"; next }
      my $enc = index($s, "$sec/") == 0;
      if ($OH ne '' && is_text($d)) { $dh = $enc ? doi_home_chua(\$d, $OH, $H) : doi_home(\$d, $OH, $H) }
      my $miss = 0; $d =~ s/\@\@DOTSTASH_(\d+)\@\@/exists $m{$1} ? do { my $w = doi_gt($m{$1}, $OH, $H); $dh++ if $w ne $m{$1}; $w } : do { $miss = 1; '' }/ge if !$enc;
      if ($miss) { print $R "THIEUMA\t$t\n"; next } }
    $dh = doi_home(\$link, $OH, $H) if $OH ne '' && defined $link;
    my $same = defined $link ? (-l $t && readlink($t) eq $link) : (-f $t && -r $t && slurp($t) eq $d);
    if ($same) { print $R "GIONG\t$t\n"; next }
    print $R "DUONGDAN\t$t\n" if $dh;
    my $old = -e $t || -l $t;
    if (!$do) { print $R($old ? 'DOI' : 'MOI', "\t$t\n"); next }
    umask(index($s, "$sec/") == 0 ? 077 : 022);
    my ($dir, $ok) = ($H, 1); my @p = split m{/}, substr($t, length($H) + 1); pop @p;
    for (@p) { $dir .= "/$_"; next if -d $dir;
      if (-e $dir || -l $dir) { $stash->($dir) or $ok = 0 }
      mkdir $dir or $ok = 0; last unless $ok }
    if ($ok && $old) { $ok = $stash->($t) }
    if (!$ok) { print $R "LOI\t$t\n"; next }
    if (defined $link) { $ok = symlink $link, $t }
    else { my $tmp = "$t.dotstash-tam"; my @st = stat $s; unlink $tmp;
      umask 077;
      if (open(my $h, '>:raw', $tmp)) { print $h $d; $ok = close $h; chmod oct($perm), $tmp; utime $st[8], $st[9], $tmp; $ok &&= rename $tmp, $t } else { $ok = 0 } }
    print $R($ok ? ($old ? 'DOI' : 'MOI') : 'LOI', "\t$t\n");
  }
  close $R or die;
}
elsif ($mode eq 'doiten') {
  my ($oh, $nh) = @ARGV; my ($ou, $nu) = map { m{([^/]+)$} } $oh, $nh; local $/; my $d = <STDIN>; $d = '' unless defined $d;
  doi_home(\$d, $oh, $nh);
  # Tên user đứng riêng: chỉ đổi ở các mục chắc chắn là tên user
  $d =~ s{^([ \t]*(?:autologin-user|User|valid users|force user|write list|read list|admin users)[ \t]*=)([^\n]*)}{my ($k, $v) = ($1, $2); $v =~ s/(?<![\w.-])\Q$ou\E(?![\w.-])/$nu/g; "$k$v"}gme;
  print $d;
}
else { die "chế độ không hợp lệ\n" }
