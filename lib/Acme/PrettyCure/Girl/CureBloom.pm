# Made by author/generate-girls.pl. Her data is in Acme::PrettyCure::Data.
use v5.44;
use experimental qw(class builtin);

class Acme::PrettyCure::Girl::CureBloom :isa(Acme::PrettyCure::Girl);

# Becomes CureBright (Splash Star's other form), transformed if she was.
method powerup {
    builtin::load_module('Acme::PrettyCure::Girl::CureBright');
    return Acme::PrettyCure::Girl::CureBright->new(is_precure => $self->is_precure);
}
