# Made by author/generate-girls.pl. Her data is in Acme::PrettyCure::Data.
use v5.44;
use experimental qw(class builtin);

class Acme::PrettyCure::Girl::CureEgret :isa(Acme::PrettyCure::Girl);

# Becomes CureWindy (Splash Star's other form), transformed if she was.
method powerup {
    builtin::load_module('Acme::PrettyCure::Girl::CureWindy');
    return Acme::PrettyCure::Girl::CureWindy->new(is_precure => $self->is_precure);
}
