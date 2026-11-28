# Only the latest stable Perl (README.md, "REQUIREMENTS"): the code is on `feature 'class'` and the
# other features of 5.44.
requires 'perl' => '5.044';
requires 'Time::Piece';

# For `image`. It is rewritten in a later step of #8, with HTTP::Tiny and without these.
requires 'Imager';
requires 'Furl';
requires 'Cache::LRU';
requires 'Net::DNS::Lite';

on 'configure' => sub {
    requires 'Module::Build::Tiny';
};

on 'test' => sub {
    requires 'Test2::V0';
    requires 'JSON::PP';
};

on 'develop' => sub {
    # v3.2.0: manage_changes in minil.toml (the change log is CHANGELOG.md)
    requires 'Minilla', 'v3.2.0';
    requires 'Pod::Markdown::Github';
    requires 'Test::Perl::Critic';
    # The version checked to format `use feature 'class'` (class, field, method, ADJUST) (#6)
    requires 'Perl::Tidy', '20260826';
};
