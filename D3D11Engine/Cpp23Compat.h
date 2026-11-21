#pragma once

/** The VS2019 STL (MSVC 14.29) implements C++20, but this codebase uses a few C++23 library
    additions. Provide minimal backports here so the call sites stay unchanged. */

#include <algorithm>
#include <functional>
#include <memory>
#include <ranges>
#include <type_traits>
#include <utility>

#if defined(_MSC_VER) && _MSC_VER < 1932 && !defined(__cpp_lib_move_only_function)

namespace std {

    template<class Sig> class move_only_function;

    template<class R, class... A>
    class move_only_function<R(A...)> {
        struct Callable {
            virtual ~Callable() = default;
            virtual R Invoke( A... args ) = 0;
        };

        template<class F>
        struct Holder final : Callable {
            F Fn;
            template<class G> explicit Holder( G&& fn ) : Fn( std::forward<G>( fn ) ) {}
            R Invoke( A... args ) override { return std::invoke( Fn, std::forward<A>( args )... ); }
        };

        std::unique_ptr<Callable> Fn;

    public:
        move_only_function() noexcept = default;
        move_only_function( std::nullptr_t ) noexcept {}
        move_only_function( const move_only_function& ) = delete;
        move_only_function& operator=( const move_only_function& ) = delete;
        move_only_function( move_only_function&& ) noexcept = default;
        move_only_function& operator=( move_only_function&& ) noexcept = default;

        template<class F, class D = std::decay_t<F>>
            requires ( !std::is_same_v<D, move_only_function> && std::is_invocable_r_v<R, D&, A...> )
        move_only_function( F&& fn ) : Fn( std::make_unique<Holder<D>>( std::forward<F>( fn ) ) ) {}

        template<class F, class D = std::decay_t<F>>
            requires ( !std::is_same_v<D, move_only_function> && std::is_invocable_r_v<R, D&, A...> )
        move_only_function& operator=( F&& fn ) {
            Fn = std::make_unique<Holder<D>>( std::forward<F>( fn ) );
            return *this;
        }

        explicit operator bool() const noexcept { return static_cast<bool>( Fn ); }
        R operator()( A... args ) { return Fn->Invoke( std::forward<A>( args )... ); }

        friend bool operator==( const move_only_function& f, std::nullptr_t ) noexcept { return !f.Fn; }
        friend bool operator==( std::nullptr_t, const move_only_function& f ) noexcept { return !f.Fn; }
        friend bool operator!=( const move_only_function& f, std::nullptr_t ) noexcept { return static_cast<bool>( f.Fn ); }
        friend bool operator!=( std::nullptr_t, const move_only_function& f ) noexcept { return static_cast<bool>( f.Fn ); }
    };

    template<class R, class... A>
    class move_only_function<R(A...) const> {
        struct Callable {
            virtual ~Callable() = default;
            virtual R Invoke( A... args ) const = 0;
        };

        template<class F>
        struct Holder final : Callable {
            F Fn;
            template<class G> explicit Holder( G&& fn ) : Fn( std::forward<G>( fn ) ) {}
            R Invoke( A... args ) const override { return std::invoke( Fn, std::forward<A>( args )... ); }
        };

        std::unique_ptr<Callable> Fn;

    public:
        move_only_function() noexcept = default;
        move_only_function( std::nullptr_t ) noexcept {}
        move_only_function( const move_only_function& ) = delete;
        move_only_function& operator=( const move_only_function& ) = delete;
        move_only_function( move_only_function&& ) noexcept = default;
        move_only_function& operator=( move_only_function&& ) noexcept = default;

        template<class F, class D = std::decay_t<F>>
            requires ( !std::is_same_v<D, move_only_function> && std::is_invocable_r_v<R, const D&, A...> )
        move_only_function( F&& fn ) : Fn( std::make_unique<Holder<D>>( std::forward<F>( fn ) ) ) {}

        template<class F, class D = std::decay_t<F>>
            requires ( !std::is_same_v<D, move_only_function> && std::is_invocable_r_v<R, const D&, A...> )
        move_only_function& operator=( F&& fn ) {
            Fn = std::make_unique<Holder<D>>( std::forward<F>( fn ) );
            return *this;
        }

        explicit operator bool() const noexcept { return static_cast<bool>( Fn ); }
        R operator()( A... args ) const { return Fn->Invoke( std::forward<A>( args )... ); }

        friend bool operator==( const move_only_function& f, std::nullptr_t ) noexcept { return !f.Fn; }
        friend bool operator==( std::nullptr_t, const move_only_function& f ) noexcept { return !f.Fn; }
        friend bool operator!=( const move_only_function& f, std::nullptr_t ) noexcept { return static_cast<bool>( f.Fn ); }
        friend bool operator!=( std::nullptr_t, const move_only_function& f ) noexcept { return static_cast<bool>( f.Fn ); }
    };

} // namespace std

#endif // move_only_function

#if !defined(__cpp_lib_ranges_contains)

namespace std::ranges {

    template<class Range, class T>
    constexpr bool contains( Range&& range, const T& value ) {
        return std::ranges::find( range, value ) != std::ranges::end( range );
    }

} // namespace std::ranges

#endif // ranges::contains
