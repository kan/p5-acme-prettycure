use v5.44;
use utf8;
use experimental qw(class builtin keyword_any signature_named_parameters);

# A girl. Each girl is a class of her own, Acme::PrettyCure::Girl::<name>, with this class as its base;
# what she is (her names, what she says, her color) is the data of Acme::PrettyCure::Data for that
# name. How she transforms with her buddies is Acme::PrettyCure::Team.
class Acme::PrettyCure::Girl;

use mro;
use Encode      qw(encode_utf8);
use Time::Piece ();
use Acme::PrettyCure::Data;
use Acme::PrettyCure::Team;
use Acme::PrettyCure::Fairy;

# The data of the girl of this class: the girl of the nearest class under Acme::PrettyCure::Girl:: that
# is in the data. __CLASS__ is the class of the object being made, so this is also right for a subclass
# of a girl: CureBright of CureBloom, or a class of a user's own outside this namespace.
field $data = data_of(__CLASS__);

field $is_precure :param = false;

ADJUST {
    $is_precure = to_boolean($is_precure);
}

sub data_of ($class) { Acme::PrettyCure::Data->girl(data_name($class)) }

# The name of the girl in the data for a class: the nearest class under Acme::PrettyCure::Girl:: that is
# in the data.
sub data_name ($class) {
    for my $c (mro::get_linear_isa($class)->@*) {
        my $name = $c =~ s/\AAcme::PrettyCure::Girl:://r;
        next         if $name eq $c;
        return $name if Acme::PrettyCure::Data->girl($name);
    }
    die "$class is not a girl of Acme::PrettyCure::Data\n";
}

# A boolean of `true`/`false`, or 0 or 1, as `true` or `false`; anything else dies.
sub to_boolean ($v) {
    die(($v // 'undef') . " is not a boolean\n")
        unless builtin::is_bool($v) || (defined $v && $v =~ /\A[01]\z/);
    return $v ? true : false;
}

method human_name   { $data->{human_name} }
method precure_name { $data->{precure_name} }
method age          { $data->{age} }
method blood_type   { $data->{blood_type} }
method color        { $data->{color} }
method fairy_name   { $data->{fairy_name} }
method message      { $data->{message} }
method image_url    { $data->{image_url} // '' }

method birthday {
    my $day = $data->{birthday} // return;
    return Time::Piece->strptime($day, '%Y-%m-%d');
}

# What she says when she transforms, a line each. In scalar context, the last line (as the subs that
# returned a list of strings did).
method challenge {
    my @lines = $data->{challenge}->@*;
    return wantarray ? @lines : $lines[-1];
}

# Who she transforms with, and how.
# The girl she is another form of, at the root of `isa` (or herself): CureBloom for CureBright.
my method base_form {
    my $name = data_name(ref $self);
    while (my $isa = Acme::PrettyCure::Data->girl($name)->{isa}) { $name = $isa }
    return $name;
}

# Her partner fairy (Acme::PrettyCure::Fairy), or none.
method fairy {
    my $name = $data->{fairy} // return;
    return Acme::PrettyCure::Fairy->new(name => $name, partner => $self->&base_form);
}

# Her forms: herself as first made, then her other forms (`forms`), by the names of their classes
# (Acme::PrettyCure::Girl::<name>).
method forms { $self->&base_form, ($data->{forms} // [])->@* }

# She in another of her forms (a name of `forms`), transformed if she is.
method form ($name) {
    die "$name is not a form of " . $self->human_name . "\n"
        unless any { $_ eq $name } $self->forms;
    my $class = "Acme::PrettyCure::Girl::$name";
    builtin::load_module($class);
    return $class->new(is_precure => $is_precure);
}

# Her stronger form: the first of her other forms.
method powerup {
    my (undef, $form) = $self->forms;
    die $self->human_name . " has no other form\n" unless defined $form;
    return $self->form($form);
}

method series_name     { $data->{series} }
method transform_style { $data->{transform} }
method needs           { $data->{needs} }
method call            { $data->{call} }

# Whether she is transformed. Given a value, sets it: a boolean, or 0 or 1.
method is_precure (@value) {
    $is_precure = to_boolean($value[0]) if @value;
    return $is_precure;
}

method name { $is_precure ? $self->precure_name : $self->human_name }

# Prints a line in her color.
method say ($text) {
    my $color = $self->color;
    print "\e[38;5;${color}m" if defined $color;
    print encode_utf8("$text\n");
    print "\e[0m" if defined $color;
}

# Transforms with the buddies, as her series does (Acme::PrettyCure::Team).
method transform (@buddies) {
    return Acme::PrettyCure::Team->for_girl($self)->transform($self, @buddies);
}

# Transforms her alone, without her team: what each girl says when she transforms. Called by
# Acme::PrettyCure::Team.
method transform_alone {
    die "already transformed\n" if $is_precure;
    $is_precure = true;
    $self->say($_) for $self->challenge;
    return $self;
}

# Shows her image in the terminal (Acme::PrettyCure::Image::Terminal), fetched from the official site
# the first time and kept in the cache after that (Acme::PrettyCure::Image).
#
#   $girl->image;                                    # the best way the terminal has, 40 cells wide
#   $girl->image(protocol => 'halfblock', width => 20);
method image (
    :$protocol  = 'auto',
    :$width     = 40,
    :$fh        = \*STDOUT,
    :$http      = undef,
    :$cache_dir = undef
    )
{
    my $url = $self->image_url or die $self->human_name . " has no image\n";
    require Acme::PrettyCure::Image;
    require Acme::PrettyCure::Image::Terminal;
    my $image = Acme::PrettyCure::Image->new(
        url  => $url,
        http => $http,
        defined $cache_dir ? (cache_dir => $cache_dir) : (),
    );
    print {$fh} encode_utf8(
        Acme::PrettyCure::Image::Terminal->render(
            $image->imager,
            protocol => $protocol,
            width    => $width
        )
    );
    return $self;
}

__END__

=encoding utf8

=head1 NAME

Acme::PrettyCure::Girl - a girl of Pretty Cure

=head1 SYNOPSIS

  my ($tsubomi,) = Acme::PrettyCure->girls('HeartCatch');
  say $tsubomi->name;

  $tsubomi->transform;

  say $tsubomi->name;

=head1 DESCRIPTION

The base class of every girl (C<Acme::PrettyCure::Girl::CureXxx>). Her data is in
L<Acme::PrettyCure::Data>.

=head1 METHODS

=head2 name

return her name. if she transformed, return precure name.

=head2 transform

  $girl->transform(@buddies);

she transforms with her buddies, as her series does.

=head2 fairy

  my $fairy = $saki->fairy;    # フラッピ

her partner fairy, as an C<Acme::PrettyCure::Fairy> object (C<name>, C<partner>), or none.

=head2 forms, form, powerup

  my @forms  = $saki->forms;                # CureBloom CureBright
  my $bright = $saki->form('CureBright');
  my $bright = $saki->powerup;              # her first other form

her other forms, by the names of their classes. C<form> and C<powerup> return her in that form,
transformed if she is.

=head2 image

  $girl->image;
  $girl->image(protocol => 'halfblock', width => 20);

shows her image in the terminal. The image is fetched from the official site the first time (over
HTTPS, with HTTP::Tiny) and kept in C<$XDG_CACHE_HOME/acme-prettycure> (C<~/.cache/acme-prettycure>)
after that. C<protocol> is the way it is drawn (C<auto> by default):

=over 4

=item * C<kitty> - the Kitty graphics protocol (Kitty, WezTerm, Ghostty)

=item * C<iterm2> - the inline images of iTerm2

=item * C<sixel> - Sixel (foot, mlterm, ...)

=item * C<halfblock> - 24-bit colors and the upper half block, in any terminal

=back

C<auto> tells it from the environment (C<ACME_PRETTYCURE_IMAGE_PROTOCOL>, C<TERM>, C<TERM_PROGRAM>, ...)
and the answer of the terminal to DA1. C<width> is in cells (40 by default). Reading JPEG and GIF needs
L<Imager::File::JPEG> and L<Imager::File::GIF>.

=head2 attributes

- human_name
- precure_name
- (fairy_name)
- birthday
- age
- blood_type

=head1 AUTHOR

Kan Fushihara E<lt>kan.fushihara at gmail.comE<gt>

=head1 SEE ALSO

C<Acme::MorningMusume>, C<Acme::AKB48>

=head1 LICENSE

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

=cut
