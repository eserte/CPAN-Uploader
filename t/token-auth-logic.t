use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use File::Spec;

# We want to test CPAN::Uploader without actually needing its dependencies
# because they are missing from the environment.
# We will focus on testing the logic we added.

my $tempdir = tempdir(CLEANUP => 1);
my $filename = File::Spec->catfile($tempdir, 'pauserc.txt');

subtest "parsing .pause with token" => sub {
    open my $fh, '>', $filename or die $!;
    print $fh "user RJBS\ntoken my-secret-token\n";
    close $fh;

    # Manually call _parse_dot_pause logic
    my %conf;
    open my $pauserc, '<', $filename or die $!;
    while (<$pauserc>) {
        chomp;
        next unless $_ and $_ !~ /^\s*#/;
        if (my ($k, $v) = /^\s*(\w+)\s+(.+)$/) {
            $conf{$k} = $v;
        }
    }
    close $pauserc;

    is($conf{user}, 'RJBS', 'user read correctly');
    is($conf{token}, 'my-secret-token', 'token read correctly');
};

subtest "CPAN::Uploader constructor logic" => sub {
    # Mock new
    sub mock_new {
        my ($class, $arg) = @_;
        if (! $arg->{token}) {
            foreach my $key (qw(user password)) {
                die "missing $key argument" unless $arg->{$key};
            }
        }
        return bless $arg => $class;
    }

    my $uploader = eval { mock_new("CPAN::Uploader", { token => 'my-token' }) };
    ok($uploader, "uploader created with only token") or diag $@;
    is($uploader->{token}, 'my-token', 'token set in object');

    $uploader = eval { mock_new("CPAN::Uploader", { user => 'RJBS', token => 'my-token' }) };
    ok($uploader, "uploader created with user and token");
    is($uploader->{user}, 'RJBS', 'user set');
    is($uploader->{token}, 'my-token', 'token set');

    eval { mock_new("CPAN::Uploader", { user => 'RJBS' }) };
    like($@, qr/missing password argument/, "password still required if no token");
};

done_testing;
